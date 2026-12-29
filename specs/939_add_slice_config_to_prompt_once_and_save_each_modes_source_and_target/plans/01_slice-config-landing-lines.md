# Implementation Plan: Task #939

- **Task**: 939 - Add /slice --config: prompt once for each mode's source and target and save them as the declaration
- **Status**: [IMPLEMENTING]
- **Effort**: 8 hours
- **Dependencies**: 938 (completed; it landed the declared per-mode entry shape and its reader)
- **Research Inputs**: None
- **Artifacts**: plans/01_slice-config-landing-lines.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

`/slice` gains one flag, `--config`, which asks three questions in one pass (the line `--stack`
lands on, where `--pr` takes its commits from, the line `--pr` submits to) and has a script write
the answers into the repository's own `landing_lines` declaration, byte-for-byte untouched outside
that one key. A `/slice --stack` or `/slice --pr` that finds its mode undeclared runs the same
step before prompt 1, saves, and continues; afterwards the target is printed, never asked. The
work is one `config` subcommand in `slice-series.sh`, a changed resolution order in its keyed
`landing-mode get`, the command text, and four documents. Done when the task's five DONE-WHEN
clauses hold as suite assertions and the deployed tree carries the result.

No research round ran for this task: the description is a specification (objective, edit
targets, acceptance bar), and every code fact below was read at `b448ac997` in this dispatch. Every
edit target is a source-store path under `agent-system/extensions/`, which this repository owns;
the deployed `.claude/**` mirror is regenerated in Phase 3 and never edited by hand.

### Research Integration

No research report. Premises checked against live state at `b448ac997`:

| Description line | Result |
|---|---|
| "Today prompt 1 asks for a target on every fresh cut" | Partly superseded. `commands/slice.md` STEP 2 already prints the declared target of a named mode without asking, when exactly one declared line lists it and no `continue` candidate exists. It still asks whenever a series is in flight on that line, which is the second typed line of both workflows, and whenever nothing is declared. |
| "landing-mode get's order" | Confirmed. The keyed form resolves `last-used`, then `declared`, then `last-used-legacy`, then `default`, and its `declared` step is an empty branch in `ss_cmd_landing_mode`. |
| "the store the promote path reads" | Confirmed: `.claude-extensions.json` at the project root, read by `batch_admission_landing_lines`. The file is tracked here, 2-space indented, and holds three top-level keys and no `landing_lines`. |
| "`--config` must match no mint prefix" | Confirmed for `/slice --config` alone: `please-grant.sh` mints only on a `--pr` or `--stack` word. See PD10 for the refused combination. |
| "Candidates ... marked with what the forge reports" | The forge read cannot live in `slice-series.sh`: its suite statically refuses a forge API invocation there. See PD2. |

### Prior Plan Reference

No prior plan for this task. From the predecessor's plan and summary
(`specs/938_let_slice_pr_open_a_request_series_from_a_stack_lines_own_landed_commits/`), used for
calibration only: `test-slice-series.sh` and `test-please-grant.sh` resolve their subjects
deploy-tree-first, so every pre-redeploy run sets `CORE_TEST_SUBJECT_MODE=source-store`; the
deploy suites fail under that override and are run without it; the description's size estimate
was exceeded about fivefold; and a wide covering run does not fit one bounded foreground call on
a loaded host (CARRIED-UNVERIFIED from that summary's Verification section).

### Roadmap Alignment

`specs/ROADMAP.md` lists this task under "Open tasks in no batch"; it advances no milestone.

## Goals & Non-Goals

**Goals**:
- `/slice --config` asks the three questions in one pass, prints the `--stack` source (the
  declared `integration_branch`) and never asks for it, and with nothing to change prints the
  current pairs.
- A script writes the answers to `.claude-extensions.json`'s `landing_lines` key, in the entry
  shape the existing reader accepts with no dropped-entry warning, leaving every other byte of
  the file as it was.
- A `/slice --stack` or `/slice --pr` whose mode is undeclared runs the same step first, saves,
  and continues; with the mode declared, prompt 1 is printed. A description naming another
  target overrides for that invocation and saves nothing.
- Candidates are the remote's branches, marked with the operator's permission and each branch's
  protection; a `--stack` target the operator cannot push to directly is shown and not
  selectable; the check fails open with one printed line.
- A declared line outranks a last-used record for the same line.
- `--config` is refused beside `--pr` or `--stack`, builds nothing, pushes nothing, and names any
  series a changed pair leaves behind. Both named refusals hold.

**Non-Goals**:
- A bare `/slice` (neither flag) keeps prompt 1 as it is: it names no mode, so there is no
  declared pair to read for it (PD8).
- No edit to `hooks/please-grant.sh` or `core/scripts/lib/batch-admission-lib.sh`; both are read
  only. The entry shape is the reader's and is not defined a second time.
- No new store, no second flag, and no sub-flags on `--config`.
- No in-flight series document is rewritten; a series keeps its recorded target and mode.
- `config set` does not consult the forge: the forge marks decide what the question offers and
  nothing else.
- This repository's own `.claude-extensions.json` gains no `landing_lines` from this task.
- The `rebuild_due=yes` report on a fresh commit-cut chain and the pr mint arm's fixed remote
  name are pre-existing and untouched.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The description's "Net: +250" is exceeded; the per-phase estimates below sum to about 720 | L | H | Stated here rather than asserted away. The implementer records the measured total in the summary. |
| A pre-redeploy suite run exercises the stale deployed copy and proves nothing about the edit | H | H | Every covering run in Phases 1 and 2 sets `CORE_TEST_SUBJECT_MODE=source-store`, except `test-deploy-orphans.sh`, which reads the source store by construction. Baselines were measured the same way. Phase 3 re-runs the edited suites against the deployed tree. |
| The forge fields behind "cannot push directly" were not verified against a live forge | M | M | Carried as Phase 2's Scope Hypothesis with a one-read confirmation. The classifier maps any absent field to `unknown`, and `unknown` is selectable, which is the task's own fail-open rule. Suite cases use canned answers, never a live forge. |
| The in-place write disturbs bytes outside `landing_lines` on a layout nobody anticipated | H | L | The key's span is located by a real JSON tokenizer, not by line shape; the result is checked against an independently computed value before the swap; any failed check refuses `48` and writes nothing (PD4). |
| A deploy rewrites `.claude-extensions.json` while `config set` runs | M | L | `set` re-reads the file immediately before the rename and refuses `48` if it changed. The command commits the file only when it was clean before the write (PD9). |
| The order change alters what a bare `/slice` resolves on a declared line whose last-used record disagrees | L | M | Intended and stated in both contracts. It can fire only in a repository that declares lines. |
| A flagged invocation now continues an unfinished series without asking, so a re-cut is no longer one question away | M | M | PD7 states the rule and the route that remains (a bare `/slice`). Both contracts carry it. |
| The script's own suite refuses text the new code is likely to contain: a literal default remote or branch name anywhere in the file, and a forge API invocation on any non-comment line | M | H | Named in Phase 1's first task. Examples use placeholder names; the forge read stays in the command. |
| `/slice --config --pr` is refused by the command after the hook has already minted | L | L | The refusal line says a grant may have been minted and expires unspent; the contract records it (PD10). |
| A wide covering run meets the per-suite time bound on a loaded host | M | M | Phase 2's list is run in groups; a suite whose only failure is the time bound is re-run alone before it is read as a regression. |
| Concurrent writers share this tree | M | M | Each phase commits only its declared paths, and the `line_count` correction uses the narrowed `--only` form. |

## Decisions

- **PD1. One subcommand, three actions.** `slice-series.sh config get | candidates | set`. The
  command asks and prints; the script reads, classifies, refuses and writes. Rejected: three
  top-level subcommands (three entries in every usage list for one feature), and doing the write
  in the command text (not testable, and the task requires a script).
- **PD2. The forge read lives in the command; the script classifies its raw answer.**
  `test-slice-series.sh` refuses a forge API invocation on any non-comment line of
  `slice-series.sh`, and the script's header promises it. `config candidates` therefore takes the
  forge's answer as `--facts <path|->` and performs no forge call, which also makes the
  unreachable-forge case a plain suite case: no facts, empty facts, or an error body.
- **PD3. A line `--config` creates gets the literal `<remote>/<branch>` as its `id`.** That is
  the value `reconcile` already writes into `landed[]` for an undeclared target, so declaring a
  line this way never orphans an existing entry. An entry that already exists keeps its `id` and
  every key the step does not set.
- **PD4. The write is a text splice, verified, or it does not happen.** A whole-file `jq`
  rewrite reflows 138KB of unrelated keys. The span of the top-level `landing_lines` value is
  located with `python3`'s `json.JSONDecoder.raw_decode` walked over the top-level members
  (`python3` is already on the commit path, in `git-commit-scoped.sh`), replaced, or the member
  is inserted first in the object when absent. Before the swap the result must parse, equal
  `jq '.landing_lines = $new'` of the original under `jq -S`, and be accepted by
  `batch_admission_landing_lines` with empty stderr. Rejected: a line-anchored `sed` splice,
  which is correct only for one layout and silently wrong for the next.
- **PD5. Resolution order: `declared`, `last-used`, `last-used-legacy`, `default`.** A plain
  reorder, as the description names it. Rejected: keeping `last-used` first when its mode is
  among the declared line's modes. That needs two rules where one serves, and the declaration
  standard already says a list's first member is what a bare `/slice` resolves for the line.
- **PD6. The step asks what is undeclared; `--config` asks everything.** One step, reached two
  ways. On a first run it asks only the questions whose answer is not yet declared, so a
  repository is prompted once; under `--config` it asks all three with the current answer
  offered first. Each target question carries a "not used here" answer, which leaves that mode
  undeclared.
- **PD7. With a flag named, an unfinished series on the resolved line continues without a
  question.** Today the declared-target rule stands down whenever a `continue` candidate exists,
  so the second typed line of both workflows still asks. After this change: resolve the target
  (declared, just configured, or named in the description), run `series-find` on that exact
  line, and go to STEP 6 when it reports fewer merged than total; otherwise cut fresh. The
  existing series-lock refusal still fires when the flag disagrees with that series' mode.
  Re-cutting an unfinished series stays reachable through a bare `/slice`.
- **PD8. A bare `/slice` is unchanged.** The description defines the first-run prompt for
  `--stack` and `--pr` only, and a mode-less invocation has no pair to read.
- **PD9. `--config` commits the declaration, alone, when that is safe.** The file is tracked and
  is rewritten by every deploy phase, so an uncommitted declaration would be swept into an
  unrelated task's commit. The command commits it by explicit path with subject
  `slice: declare landing lines`, mirroring STEP 1's reconcile commit, only when the file is
  tracked and was clean before the write; otherwise it prints one line saying the file was left
  uncommitted and why. Nothing is pushed.
- **PD10. The refused combination cannot un-mint.** `please-grant.sh` runs at prompt time and
  mints on a `--pr` or `--stack` word before the command reads its arguments. The hook is read
  only here, so the refusal says so in its own line and the grant expires unspent.
- **PD11. Three paths outside the task's creation-time `file_scope` are declared.**
  `git/scripts/tests/test-please-grant.sh` gains `/slice --config` in its existing
  mints-nothing loop, the only place that claim can be asserted. The two `index-entries.json`
  files carry the `summary` and generated `line_count` of the two rewritten notes.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1, 2 |

Phases within the same wave can execute in parallel. The plan is sequential: the command text
calls the subcommand Phase 1 adds, both phases edit `test-slice-series.sh`, and the redeploy
needs both.

**Baselines measured at plan time**, at `b448ac997` with the `agent-system/` tree clean. Suites
were run from the source store with `CORE_TEST_SUBJECT_MODE=source-store` unless a row says
otherwise:

| Check | Result |
|---|---|
| `test-slice-series.sh`, alone | 298 passed, 0 failed |
| `test-please-grant.sh`, alone | 95 passed, 0 failed |
| Phase 1's selector list (11 suites), one `run-all.sh --only` pass | 11 passed, 0 failed |
| Phase 2's selector list: `test-deploy-orphans.sh` without the override | 1 passed, 0 failed |
| Phase 2's selector list: the other 34 suites, in three passes (6 inside the Phase 1 pass, 25, and the 3 gate-equivalence suites) | 34 passed, 0 failed |
| The 38 further suites the selector returns once `.claude-extensions.json` joins the path set (Phase 3's touched-path run) | 36 passed with the override (`test-update-task-status.sh` run alone); `test-deploy-propagation.sh` and `test-common-lib.sh` passed without it. `test-common-lib.sh` fails under the override: its own deploy-tree-first case is defeated by it |
| `check-task-references.sh --quiet <path>` and `check-record-versioning.sh --quiet <path>`, each of the 8 hand-edited targets | exit 0 for all 8 |
| `lint/lint-shellcheck.sh --quiet <path>`, each of the 3 shell targets | exit 0 for all 3 |
| `generate-context-line-counts.sh --check` | all `line_count` values exact |
| `verify-deploy.sh --skip-slow --only-gate 3,4,5,13` | PASS, 5 checks, 0 failures |

Gate 5's content-hash equality passed at the same commit, so the deployed copies of every suite
subject were byte-identical to the source store when these were measured.

### Phase 1: `slice-series.sh` reads, classifies and writes the declared pairs [COMPLETED]

**Goal**: The script answers "what is declared for each mode", writes a changed answer into
`.claude-extensions.json` without disturbing anything else, marks candidate branches from a
forge answer it is handed, and resolves a declared line ahead of a last-used record.

**Tasks**:
- [x] Header, usage and dispatch: add `config get | candidates | set` to SUBCOMMANDS, codes 46
      to 48 to EXIT CODES, the usage lines to `ss_usage`, and `config` to both "expected one of"
      lists in `ss_main`; restate the keyed `landing-mode get` order wherever the header gives
      it. State the current design only. Two static assertions in this file's own suite bind the
      text written here: no literal default remote or branch name anywhere in the script,
      comments included, and no forge API invocation on a non-comment line. Use placeholder
      names in every example. *(completed)*
- [x] `config get [--mode <pr|stack>]`, the read direction. Read-only, exit 0. From
      `batch_admission_landing_lines .` and `batch_admission_integration_branch .`, print one
      line per mode in this grammar, then the left-behind lines of the next task:
      ```
      CONFIG mode=stack state=declared target=<remote>/<branch> line=<id> source=<integration branch|undeclared>
      CONFIG mode=pr state=declared target=<remote>/<branch> line=<id> source=<work-ref|line:<id>>
      CONFIG mode=<pr|stack> state=undeclared
      CONFIG mode=<pr|stack> state=ambiguous lines=<id>,<id>
      ```
      `declared` means exactly one declared line lists the mode; `ambiguous` means two or more. *(completed)*
- [x] The left-behind report, one function shared by `get` and `set`: for every series document
      under `specs/.orchestration/slices/` with fewer merged slices than total, print
      `SERIES <series_id> mode=<pr|stack> target=<remote>/<branch> left_behind=yes` when its
      own mode is `state=declared` and its target is not that mode's declared target, or when
      it records a `source` the declared pr line no longer names. A mode that is undeclared or
      ambiguous leaves nothing behind. Degrade and skip an unreadable document, as
      `series-find` does. *(deviation: altered — the pr half is symmetric: a work-ref-cut series on a line that now names a source is named too, since the description speaks of a changed pair)*
- [x] `config set [--stack-target <remote>/<branch>|none] [--pr-target <remote>/<branch>|none]
      [--pr-source <work-ref|stack>]`, the write direction. An omitted flag keeps what is
      declared. Build the new array from the file's own raw entries (never the reader's
      normalized echo, so no `modes` key is written back): for each answered mode, remove it from
      every entry's `mode` and drop an entry left with none; add it to the entry whose `remote`
      and `branch` equal the answer, creating `{id, remote, branch, mode}` with the literal
      `<remote>/<branch>` as `id` when there is none (PD3). Write `mode` as one string, or as the
      list `["stack", "pr"]` when one branch serves both. `--pr-source stack` sets the pr entry's
      `source` to the stack line's `id`; `work-ref` removes it; omitted, a `source` equal to the
      stack line's previous `id` follows the stack line and any other value is kept verbatim.
      `<remote>/<branch>` splits on the first `/`, as `series-find` splits it. *(completed)*
- [x] The refusals of `set`, each by name and each writing nothing: `46
      stack_target_is_integration_branch` (the answered `--stack` branch equals the declared
      `integration_branch`; stack mode moves the local target ref, which `build` refuses while
      that branch is checked out); `47 pr_target_is_its_source` (the pr source is the stack line
      and both targets are the same line); `48 declaration_unwritable` (no file, not a JSON
      object, `python3` absent, a failed verification, or the file changed during the write);
      `2 usage_error` for `--pr-source stack` with no stack line declared or answered. *(completed)*
- [x] The write itself (PD4): read the file's bytes; when the new array equals the declared one,
      print `CONFIG unchanged` and touch nothing. Otherwise splice the new value over the
      existing `landing_lines` span, or insert the member first in the top-level object using
      the file's own member indentation, one entry per line as the declaration standard's
      examples are laid out. Before the swap require: the result parses; it equals
      `jq '.landing_lines = $new'` of the original bytes under `jq -S`; and
      `batch_admission_landing_lines` over a scratch copy echoes every entry with empty stderr.
      Then re-read the file, require the original bytes, and rename a temp file in the same
      directory over it. Print `CONFIG written path=<path>`, then `config get`'s output. *(completed)*
- [x] Before writing the classifier, confirm the forge fields of the Scope Hypothesis with one
      read against this repository's own remote, and record the answer's shape in the
      classifier's comment. If the read cannot be made from this dispatch, write the classifier
      to the hypothesised shape, keep every absent field mapping to `unknown`, and name the
      unconfirmed fields in the summary. *(completed: GitHub shape confirmed by one read-only GraphQL query against this repository; GitLab fields unconfirmed, no GitLab remote here)*
- [x] `config candidates --remote <remote> [--forge <github|gitlab>] [--facts <path|->]`.
      Read-only. List the remote-tracking branches of `<remote>` (not `HEAD`, not `slice/*`),
      one `BRANCH <name> protection=<none|protected|unknown> stack=<ok|no:<reason>>
      serves=<stack|pr|stack,pr|->` line each, after one `FORGE <forge> permission=<word>`
      line. `stack=no:` reasons: `integration-branch`, `no-push-permission`,
      `no-direct-push`. With no facts, empty facts, unparsable facts, or an answer lacking the
      expected shape, print exactly one `FORGE unreachable: permission and protection are
      unknown; every branch is selectable` line and mark every branch `protection=unknown
      stack=ok`, the integration-branch rule excepted. A branch the answer does not mention is
      `unknown` and selectable. *(completed)*
- [x] Keyed `landing-mode get` order (PD5): source `lib/batch-admission-lib.sh` as `reconcile`
      does, find the declared entry whose `remote` and `branch` equal the `--target` halves, and
      resolve `declared` (its `mode`), then `.lines[key]` (`last-used`), then the legacy `.mode`
      (`last-used-legacy`), then `pr` (`default`). The bare form and both `set` forms are
      unchanged. Replace the function comment's account of an unwired step with the order as it
      stands. *(completed)*
- [x] Suite, round trip in both topologies, from a fixture declaring nothing: one target for
      both modes, and a stack line feeding a pr line. After each `set`, the reader echoes every
      entry with empty stderr, `config get` prints the pairs back, and a second identical `set`
      prints `CONFIG unchanged` and leaves the file byte-identical. *(completed)*
- [x] Suite, byte identity: a fixture file whose other keys are laid out irregularly (a compact
      object, an expanded array, a key order `jq -S` would change), and a one-line compact file.
      After an insert, deleting the inserted member restores the original bytes; after a second
      `set` with different answers, every byte outside the member is unchanged. A hand-authored
      entry with its own `id` and an extra key survives a `set` that keeps its branch. *(completed)*
- [x] Suite, refusals and forge: 46 and 47 each leave the file byte-identical; 48 for a missing
      file; `state=ambiguous` for two lines listing one mode. `candidates` over a canned answer
      per forge (an open branch, a protected one, the integration branch), and over the three
      unreachable shapes, each printing the one line with every branch but the integration
      branch selectable. *(completed)*
- [x] Suite, precedence and left-behind: a declared stack-only line with a `.lines` record
      saying `pr` resolves `mode=squash source=declared`; the existing keyed cases over an
      undeclaring fixture pass unedited. A series document on the old target is named
      `left_behind=yes` after a `set` that moves the pair, by `get` as well, and a fully merged
      document is not named. *(completed)*
- [x] `test-please-grant.sh`: add `/slice --config` to the existing loop of prompts that mint
      nothing (PD11). *(completed)*
- [x] Re-run the suite's static assertions over the script: the forbidden-verb check in both
      positions, and the no-default-name check. *(completed: all three forbidden-verb positions and the no-default-name check pass over the extended script)*

**Timing**: 4 hours

**Depends on**: none

**Verification Tier**: interface

**Scope Hypothesis**: In `slice-series.sh`, about 60 lines for the read direction (`get` and
the left-behind report), about 130 for the write direction (`set`, its refusals, the splice),
about 50 for `candidates` and about 20 for the order change; about 240 in the suite (this
plan's estimates; nothing measured). The forge fields are hypotheses, not verified against a
live forge in this dispatch: GitHub GraphQL `repository.viewerPermission` and
`ref.refUpdateRule { viewerCanPush requiredApprovingReviewCount requiredStatusCheckContexts }`,
read as "no direct push" when the rule is present and `viewerCanPush` is false, the review
count is not null, or the context list is non-empty; GitLab's branches API `protected` and
`can_push`, and the project's `permissions.project_access.access_level`. Only `gh repo view
--json`'s `viewerPermission` was confirmed, from the local CLI's own field list (gh 2.106.0).
Codes 46 to 48 are unused: `grep -c 'ss_refuse 4[6-9]'` on
the script returned 0 at `b448ac997`; confirm before the edit. The reader accepts an empty-string
`remote`, which the suite's fixtures use (`--target "/<branch>"`); confirm by reading
`batch_admission_landing_lines`' verdict filter before writing fixtures. `python3` is reachable
from the suite's sandbox through the ordinary `PATH` that `run_ss` inherits; confirm with one
`set` case before writing the rest.

**Tier Justification**: The script gains a subcommand and a changed resolution order that the command text and four documents read, so the covering check is the selector's list for these three paths, run from the source store: `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-delivery-cause-report.sh,test-guard-git-push.sh,test-please-grant.sh,test-record-stash-provenance.sh,test-slice-ci-tracker.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-solver-offload-provider-seam.sh,test-state-write-roadmap-regen.sh,test-suite-selection-dual-copy.sh`.

**Files to modify**:
- `agent-system/extensions/git/scripts/slice-series.sh` - config subcommand, the write, the classifier, keyed landing-mode order
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - round trip, byte identity, refusals, forge, precedence, left-behind
- `agent-system/extensions/git/scripts/tests/test-please-grant.sh` - one prompt added to the mints-nothing loop

**Verification**:
- The `run-all.sh --only` invocation in Tier Justification exits 0. All 11 suites passed at the
  baseline, so the criterion is absolute.
- `test-slice-series.sh` reports more than 298 passed and 0 failed; `test-please-grant.sh`
  reports more than 95 passed and 0 failed. Both run with the source-store override.
- `bash .claude/scripts/lint/lint-shellcheck.sh --quiet <path>` exits 0 for each of the three
  files.
- `bash .claude/scripts/check-task-references.sh --quiet <path>` and
  `bash .claude/scripts/check-record-versioning.sh --quiet <path>` exit 0 for each. These three
  lint scripts are not edited by this plan, so their deployed copies are current.
- Deployed-vs-source drift (gates 3, 5 and 13 of `verify-deploy.sh`) is not asserted here; it is
  deferred by name to Phase 3's redeploy.

---

### Phase 2: The command and the documents carry `--config` [COMPLETED]

**Goal**: `/slice --config` exists as typed; a flagged `/slice` asks no target question once its
mode is declared; the contract, the declaration standard and the two extension documents state
the model once.

**Tasks**:
- [x] `commands/slice.md`, frontmatter and Usage: the argument hint and the usage line read
      `[--pr | --stack | --config]`; one Usage paragraph says what `--config` does and that
      where each mode draws from and lands is declared, not typed per cut. Update the sentence
      giving the mode order for an invocation naming neither flag. *(completed)*
- [x] Argument parsing: strip `--config` with the other flags. Immediately after the existing
      mutual-exclusion refusal, refuse `--config` beside `--pr` or `--stack` in one line that
      names both words and adds that any grant the typed line minted expires unspent (PD10);
      STOP before STEP 1. `--review` and `--local-greenness` beside `--config` have nothing to
      act on: print one line saying so and go on. *(completed)*
- [x] STEP 1 under `--config`: run it as written (reconcile, admission, remote, fetch), then the
      configuration step, then STOP. Nothing is built, pushed or opened on this path. *(completed)*
- [x] A new section, "The configuration step", after STEP 1: a named section, not a numbered
      step, so the STEP numbering and every assertion keyed on it stay put. Reached by
      `--config`, and from STEP 2 when the named mode is undeclared. It prints the current pairs from `config get`; prints the `--stack`
      source as the declared `integration_branch` and asks nothing about it; performs the one
      forge read and pipes it to `config candidates`, printing the marked table; asks in ONE
      `AskUserQuestion` call (PD6), at most four options per question, never offering a
      `stack=no:` branch as the `--stack` target and refusing one that is typed for it; calls
      `config set`; prints a named refusal verbatim and STOPS. Free text beside `--config`
      that answers a question unambiguously answers it, printed and not asked, as a
      description already does for prompt 1. *(completed)*
- [x] The forge read inside that step, in the shape Phase 1 confirmed: detect the forge as
      STEP 2's open-request item already does. GitHub: one `gh api graphql` read of the
      repository's `viewerPermission` and each branch's `refUpdateRule`. GitLab: `glab api`
      reads of the project and its branches, joined into one object. Any failure passes no
      facts, which `candidates` reports in one line. *(completed)*
- [x] The commit (PD9): note before `config set` whether `.claude-extensions.json` is tracked
      and clean; after `CONFIG written`, commit that one path by `git-commit-scoped.sh` with
      subject `slice: declare landing lines` when both held, else print one line saying it was
      left uncommitted and why. On a first run, re-read the work ref's commit after this commit
      and print the work ref line again, so the cut reads the commit the output names. *(completed)*
- [x] `--config` output: the resulting pairs and every `SERIES ... left_behind=yes` line,
      rendered with the typed line that continues it (`/slice --<mode> <remote>/<branch>`) and
      the note that one series per mode per work ref can push at a time. *(completed)*
- [x] STEP 2 with a flag named (PD7), replacing the inline declared-target filter with
      `config get --mode`: (a) a description naming exactly one other branch is this
      invocation's target, printed with the declared line named as unchanged, writing neither
      the declaration nor the per-line record; (b) else `state=declared` prints the target;
      `state=undeclared` runs the configuration step and reads again, and STOPS with one line
      when the mode was answered "not used here"; `state=ambiguous` asks
      among those declared lines only and saves nothing; (c) with the target known,
      `series-find` on that exact line: fewer merged than total continues at STEP 6, printed,
      subject to the existing series-lock refusal; otherwise a fresh cut goes on. Print
      `config get`'s left-behind lines for the named mode. The source resolution and its four
      refusals, and everything for an invocation naming neither flag, stay as they are. *(completed)*
- [x] STEP 2's mode resolution and printed landing line: the `landing-mode get` source list in
      its new order. *(completed)*
- [x] `slice-landing-modes.md`: a "Configured Lines" section (the three questions, what is
      printed and not asked, the entry shapes written for each topology, the two refusals, the
      advisory forge marks and their one-line fail-open, the left-behind rule, PD7's continue
      rule, PD10); the resolution order in "The Keyed Record" and in "Finding "The" In-Flight
      Series"; one sentence in "What Neither Mode Does" that `--config` builds and pushes
      nothing. State the current design only. *(completed)*
- [x] `repo-level-declarations.md`: in "The `landing_lines` Declaration", say that `/slice
      --config` writes the key and that a hand-authored one stays valid, with the `id` it
      gives a new line; in "The Landing-Mode Record", the new order and that a declared line
      outranks the record; the Overview's and the Sibling-Key Index's one-line descriptions
      where they call the key hand-authored only. *(completed)*
- [x] `git/README.md`, "Landing Modes": `--config` in two or three sentences and the corrected
      mode order. `git/EXTENSION.md`: edit the `/slice` row's Usage cell in place; add no row. *(completed)*
- [x] Registration descriptions: read `git/index-entries.json`'s `summary` for
      `contracts/slice-landing-modes.md` (it enumerates that file's sections) and
      `core/index-entries.json`'s `summary` for `standards/repo-level-declarations.md` against
      the rewritten text and correct each, or record that it still holds after reading it.
      `git/README.md` names the contract in its Membership list with no description, and
      `core/README.md` has no row for the standard; confirm both at HEAD. Then
      `bash .claude/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/git/context/contracts/slice-landing-modes.md,agent-system/extensions/core/context/standards/repo-level-declarations.md`. *(completed: both summaries corrected; git/README.md names the contract with no description and core/README.md has no row for the standard, confirmed at HEAD)*
- [x] `test-slice-series.sh`, static assertions over `commands/slice.md`: the argument hint
      names `--config`; the `--config` refusal sits ahead of STEP 1; the configuration step
      calls `config get`, `config candidates` and `config set`, carries exactly one
      `AskUserQuestion` block, and its text between its heading and the next names no `build`,
      no `git-push-granted.sh` and no forge create verb; STEP 2 calls `config get --mode`; the
      "Choose Target" question is reached only with neither flag named or an ambiguous
      declaration; the source list reads `declared`, `last-used`, `last-used-legacy`,
      `default`. Re-synchronize any existing STEP 2 assertion the rewrite moves text under. *(deviation: altered — five existing assertions had to move with the text, not none: STEP 1 body now ends at the configuration step heading, the upstream-of-STEP-7 scan drops the one GraphQL query line by its exact form and a new assertion pins it read-only, and the promoted hint and declared-target assertions follow the new text; the parsing paragraph was worded so test-slice-greenness.sh needs no edit)*

**Timing**: 3.25 hours

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: About 110 lines in `commands/slice.md`, about 70 across the four
documents, and about 40 of static assertions (this plan's estimates; nothing measured). STEP 2's
existing static assertions (the keyed `landing-mode get` and `set` calls and the printed landing
line inside STEP 2's body) are expected to hold without edits, because those calls stay in
STEP 2; confirm by running the suite once after the STEP 2 rewrite and before adding
assertions.

**Tier Justification**: The command text is asserted statically by `test-slice-series.sh` and the two registry files by the index and README suites, so the covering check is the selector's real suites for these eight paths, run from the source store, with the markdown paths that map to no suite covered by the scoped lints under Verification: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-deploy-orphans.sh` and `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-audit-task-proposals.sh,test-batch-admission-lib.sh,test-check-record-versioning.sh,test-check-task-references.sh,test-context-reachability.sh,test-doc-layers-lib.sh,test-engine-written-state-paths-lib.sh,test-gate3-parallel-equivalence.sh,test-gate3-strict-equivalence.sh,test-gate-cache-equivalence.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lean-src-roots.sh,test-lint-agent-contracts.sh,test-lint-dead-command-recommendations.sh,test-lint-extension-readme-table.sh,test-manifest-scripts-sync.sh,test-milestone-review-handoff.sh,test-orchestrate-batch-admit.sh,test-orchestrate-build-dispatch.sh,test-plan-file-scope-harvest.sh,test-postflight-scribe-pass.sh,test-record-version-patterns.sh,test-roadmap-command-registration.sh,test-sapience-capture.sh,test-script-inventory.sh,test-slice-ci-tracker.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-solver-offload-provider-seam.sh,test-suite-selection-dual-copy.sh,test-validate-state.sh`.

**Files to modify**:
- `agent-system/extensions/git/commands/slice.md` - frontmatter, Usage, argument parsing, the configuration step, STEP 2
- `agent-system/extensions/git/context/contracts/slice-landing-modes.md` - Configured Lines section, resolution order
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` - landing_lines and Landing-Mode Record sections
- `agent-system/extensions/git/README.md` - Landing Modes section
- `agent-system/extensions/git/EXTENSION.md` - the /slice row's Usage cell
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - static assertions over the command text
- `agent-system/extensions/git/index-entries.json` - one summary field (hand) and one line_count (generated)
- `agent-system/extensions/core/index-entries.json` - one summary field (hand) and one line_count (generated)

**Verification**:
- Both `run-all.sh --only` invocations in Tier Justification exit 0. All 35 suites passed at the
  baseline under this same split, so the criterion is absolute. Run the 34 in groups; a suite
  whose only failure is the per-suite time bound is re-run alone before it is read as a
  regression.
- `test-slice-series.sh` reports more passed than at the end of Phase 1 and 0 failed.
- `bash .claude/scripts/check-task-references.sh --quiet <path>` and
  `bash .claude/scripts/check-record-versioning.sh --quiet <path>` exit 0 for each of the five
  markdown files and the suite file.
- `bash .claude/scripts/generate-context-line-counts.sh --check` reports no wrong entry for
  either note. That script is not edited by this plan, so its deployed copy is current, and it
  writes to the source store.
- `git/EXTENSION.md` has the line count it had at `b448ac997` (14).
- Doc-lint (gate 3 of `verify-deploy.sh`) compares the deployed tree against the source store
  and is deferred by name to Phase 3's redeploy, with gates 5 and 13.

---

### Phase 3: Redeploy and close [COMPLETED]

**Goal**: The deployed tree carries every edit, and the suites this task edited pass against the
deployed copies they resolve by default.

**Tasks**:
- [x] Regenerate the deployed tree: `bash .claude/scripts/deploy-headless.sh`. *(completed: ran twice — the first run landed with one fast gate red, the eager-load total 5 bytes over its baseline; the EXTENSION.md usage cell was shortened and the second run reported landed_verify_clean)*
- [x] Confirm the deployed script carries the new surface:
      `bash .claude/scripts/slice-series.sh config get` exits 0 and prints `state=undeclared`
      for both modes, and `jq 'has("landing_lines")' .claude-extensions.json` prints `false`
      (this repository declares none, and this task adds none). *(completed)*
- [x] Run the two edited suites with no subject-mode override, so each resolves the deployed
      copy: `bash .claude/scripts/tests/run-all.sh --only test-slice-series.sh,test-please-grant.sh`. *(completed)*
- [x] Run the drift gates the earlier phases deferred here. *(completed: verify-deploy.sh --skip-slow --only-gate 3,4,5,13 exit 0, 5 checks, 0 failures)*
- [x] Run the scoped touched-path check over this task's whole declared path set, detached
      under `context/patterns/bounded-build-waiter.md`'s bounded wait. *(completed: 78 selected suites passed, 0 failed; the fallback set for the one unmapped path passed 103 of 103 and the path is recorded owed to the batch close; the complete gate set is deferred to the batch stage, not run here)*

**Timing**: 0.75 hours

**Depends on**: 1, 2

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration via deploy-headless.sh
- `.claude-extensions.json` - rewritten by deploy-headless.sh as a side effect of regeneration

**Verification**:
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4,5,13` passes with 0
  failures (green at `b448ac997`, so the criterion is absolute); these are the gates Phases 1 and
  2 deferred here by name.
- The two-suite run above exits 0 against the deployed tree, each suite's pass count at or
  above its source-store count from Phases 1 and 2.
- `bash .claude/scripts/verify-touched.sh` with this task's declared paths as explicit
  arguments: every suite it selects is observed green in this dispatch, in the narrowed run or,
  for a suite whose only failure there was the per-suite time bound, re-run alone. All 78
  suites the selector returns for the ten source paths and `.claude-extensions.json` passed at
  the baseline, so a failure is a regression. Nothing is written under `specs/` while
  `test-update-task-status.sh` runs; its contamination guard reads such a write as a failure
  (CARRIED-UNVERIFIED, from the predecessor plan's baseline note). The fallback set for paths
  that map to no suite was not measured here (CARRIED-UNVERIFIED: 103 of 103 passed, from the
  predecessor summary's Verification section).
- Under `/orchestrate`, the complete gate battery is not run as this phase's own criterion; it
  is deferred explicitly to the orchestration close. A standalone, non-orchestrated run of this
  phase runs `bash .claude/scripts/verify-deploy.sh` in full instead.

## Testing & Validation

- [x] From a fixture declaring nothing, `config set` for each topology writes a declaration the
      reader accepts with empty stderr, and `config get` prints it back (Phase 1). *(completed)*
- [x] With the mode declared, `config get --mode` reports the target and source, and the command
      text reaches no target question on that path (Phases 1 and 2). *(completed)*
- [x] Every byte of `.claude-extensions.json` outside the `landing_lines` member is unchanged by
      a write, over an irregular layout and a compact one (Phase 1). *(completed)*
- [x] A last-used record does not override a declared line (Phase 1). *(completed)*
- [x] Refusals 46 and 47 write nothing; an unreachable forge prints one line and leaves every
      branch selectable (Phase 1). *(completed)*
- [x] `/slice --config` mints nothing (Phase 1), and is refused beside `--pr` or `--stack`
      ahead of STEP 1 (Phase 2). *(completed)*
- [x] The script's static no-push, no-forge and no-default-name assertions pass (Phase 1). *(completed)*
- [x] The two edited suites pass against the deployed tree after the redeploy (Phase 3). *(completed)*

## Artifacts & Outputs

- `agent-system/extensions/git/scripts/slice-series.sh`
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh`
- `agent-system/extensions/git/scripts/tests/test-please-grant.sh`
- `agent-system/extensions/git/commands/slice.md`
- `agent-system/extensions/git/context/contracts/slice-landing-modes.md`
- `agent-system/extensions/core/context/standards/repo-level-declarations.md`
- `agent-system/extensions/git/README.md`
- `agent-system/extensions/git/EXTENSION.md`
- `agent-system/extensions/git/index-entries.json`
- `agent-system/extensions/core/index-entries.json`
- The regenerated `.claude/**` tree and `.claude-extensions.json`
- `specs/939_add_slice_config_to_prompt_once_and_save_each_modes_source_and_target/summaries/01_slice-config-landing-lines-summary.md`

## Rollback/Contingency

Each phase is one commit on declared paths. The new behaviour is reached only by `--config`, by
a flagged `/slice` whose mode is undeclared, and by the resolution order in a repository that
declares lines; a repository declaring nothing takes one new path, the first-run step, and only
when a flag is typed. To back out, revert the phase commits in reverse order with `git revert`
and re-run `bash .claude/scripts/deploy-headless.sh`; no ref is forced and no uncommitted work is
discarded. A declaration `--config` already wrote in some repository stays valid after a revert:
it is the shape the reader accepted before this task.

If the live forge read shows the hypothesised fields do not exist, the classifier maps them to
`unknown` and the feature degrades to marks without a non-selectable verdict for that forge,
which the fail-open rule permits; record it in the summary rather than blocking the phase.
