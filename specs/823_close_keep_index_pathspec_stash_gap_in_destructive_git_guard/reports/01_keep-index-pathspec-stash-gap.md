# Research Report: Task #823

**Task**: 823 - Close keep-index pathspec stash gap in destructive-git guard
**Started**: 2026-12-13T13:46:22Z
**Completed**: 2026-12-13T13:53:12Z
**Effort**: Small (2 files: guard hook + rule text; a third test file if the guard changes)
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/hooks/guard-destructive-git.sh` (full read)
- Codebase: `agent-system/extensions/core/rules/git-workflow.md` (full read)
- Codebase: `agent-system/extensions/core/context/standards/git-workflow-narrative.md` (Item 7/8 sections)
- Codebase: `agent-system/extensions/core/scripts/tests/test-guard-destructive-git.sh` (stash_revert test block)
- Codebase-wide grep for `keep-index` and pathspec-scoped `stash push` across the whole repository (`specs/`, `agent-system/`)
- A direct git experiment (scratchpad sandbox repo) isolating `--keep-index`'s actual effect on an unstaged vs. staged edit
**Artifacts**:
- This report: `specs/823_close_keep_index_pathspec_stash_gap_in_destructive_git_guard/reports/01_keep-index-pathspec-stash-gap.md`
**Standards**: report-format.md, subagent-return.md
**Landing Target**: `agent-system/extensions/core/hooks/guard-destructive-git.sh` (predicate change, if any) and `agent-system/extensions/core/rules/git-workflow.md` (rule text, always) — both source-store paths, never the deployed `.claude/` mirror.

## Executive Summary

- **Confirmed live gap**: `git stash push --keep-index -- <pathspec>` passes the guard with exit 0 on a dirty tree today. The guard's `stash_revert` detector only inspects whether a `--` separator is followed by a non-flag token; it never inspects `--keep-index` (or any other flag) at all. The rule text's "Not blocked" line lists the bare pathspec form and says nothing about `--keep-index`, so this is a documented permission, not an oversight in the text — the oversight is in the guard predicate and in what the rule-reader is led to assume it means.
- **No sanctioned workflow relies on `--keep-index` with a pathspec.** A repository-wide grep found zero occurrences of this exact form inside any script, hook, or rule file. Every occurrence outside this task's own records is either (a) this task's own description/TODO/ROADMAP/state.json entries, (b) three independent incident-log entries (`central-errors.jsonl`) recording agents hitting the exact hazard and self-correcting, or (c) one archived task's memory-candidate (`specs/vault/.../997_fix_session_liveness_reason_mislabel/.return-meta.json`) that *recommends* the same pattern as a reusable "falsifiability check" technique — i.e. the hazardous pattern being recommended forward, not a reviewed, load-bearing workflow. There is no live consumer whose removal would break anything; the carve-out is not load-bearing for `--keep-index`.
- **The plain pathspec form (`git stash push -- <pathspec>`, no `--keep-index`) IS load-bearing.** It has an explicit design rationale (`git-workflow-narrative.md`'s "Item 7 verdict": bounded blast radius, consistent with the territory-contract/`file_scope` model) and dedicated regression tests asserting it stays allowed (`test-guard-destructive-git.sh` lines ~223-226, 775, 795). Blocking it outright (Option a) would cost a reviewed, tested, intentionally-designed exemption, not merely an unused carve-out.
- **`--keep-index` does not change the working-tree-revert mechanism for the common case.** A direct git experiment confirms: for a file with only *unstaged* edits (the shape of the measured incident — an agent had just edited `import_history.py` without staging it), `git stash push -- f.txt` and `git stash push --keep-index -- f.txt` are behaviorally identical — both fully revert the file's working-tree content to HEAD. `--keep-index` only has an effect when the file was `git add`-ed first (staged), in which case the staged content is preserved in both the index and the working tree. This means Option (b)'s premise — that `--keep-index` is "the flag that makes the revert surprising" — describes a *legibility* difference (what `git status` shows afterward), not a *different hazard mechanism*. The hazard is the pathspec stash push itself; `--keep-index` is incidental to the measured incident, not causal.
- **Recommendation**: Option (a) — extend the dirty-tree `stash_revert` predicate to the pathspec form generally (snapshot-exemptible, like its siblings) — is the mechanically honest fix, since the hazard the task names applies to the pathspec form itself, not specifically to `--keep-index`. Option (b) is arguable but rests on a premise this research disproved for the dominant (unstaged-edit) case. Option (c) is the cheapest but, per the task's own framing, leaves the guard unchanged and the dispatch's measured incident un-mitigated. See Decisions and Recommendations below for the full argument on each option's own merits, as the dispatch explicitly requires.

## Context & Scope

Task 823 asks: decide and implement (research phase only here — this report, not the fix) a posture for `git stash push --keep-index -- <pathspec>`, which discards working-tree content for named paths yet is permitted today by both `guard-destructive-git.sh` and `rules/git-workflow.md`'s "Not blocked" list. The dispatch requires, before recommending a remedy: (1) confirming the gap is real by reading the guard, (2) searching the source store for any sanctioned workflow that depends on the pathspec stash carve-out (with or without `--keep-index`), and (3) arguing all three named options (a/b/c) on their own merits, including their costs, without widening the guard beyond the measured hazard.

This is a `research`-phase dispatch; the actual edit to the guard/rule lands in a later plan+implement cycle. The scope here is limited to establishing facts and recommending a posture with reasoning, per the dispatch's ACCEPTANCE criteria for the *eventual* implementation (a test demonstrating block/allow, snapshot exemption parity, existing tests passing, and rule text that stops describing a content-discarding command as unblocked without saying so).

## Findings

### Codebase Patterns

**The guard's actual logic for pathspec stash push** (`guard-destructive-git.sh` lines 629-653, `push` case of the `stash_revert` detector):
```bash
push)
  # Inspect for a `--` separator followed by at least one non-flag token (a real pathspec).
  stash_has_path_after_sep=0
  stash_seen_sep=0
  for tok in "${STASH_TOKENS[@]:-}"; do
    ...
    if [ "$stash_seen_sep" = "0" ]; then
      [ "$tok" = "--" ] && stash_seen_sep=1
      continue
    fi
    case "$tok" in
      -*) continue ;;
      *) stash_has_path_after_sep=1; break ;;
    esac
  done
  if [ "$stash_has_path_after_sep" = "1" ]; then
    continue   # falls through unblocked — MATCHED stays 0
  fi
  MATCHED=1; REASON="..."; DESTRUCTIVE_ACTION_CLASS="stash_revert"
  ;;
```
This logic is purely syntactic and flag-blind: it asks only "is there a `--` followed by at least one non-flag token anywhere in the command?" `--keep-index` appears before the `--` separator and is simply walked past as an ordinary flag token (the `case "$tok" in -*) continue ;;` branch, reached during the pre-separator walk inside the same per-token loop used by every other stash detector in the file). The detector never special-cases `--keep-index`, `-u`/`--include-untracked`, or any other value-neutral flag when a pathspec follows `--`. So `git stash push --keep-index -- import_history.py` sets `stash_has_path_after_sep=1` and falls through with `continue`, exactly as `git stash push -u -- foo.txt bar.txt` does in the existing test suite (`test-guard-destructive-git.sh:225-226`). **The gap is confirmed exactly as described in the dispatch.**

**Rule text** (`git-workflow.md`'s "Not blocked" list, line 165): `` `git stash push -- <pathspec>` `` is listed with no flag qualification and no mention that it discards working-tree content for the named paths. A reader sees "Not blocked" and reasonably infers "safe," which is the exact gap the dispatch names in the rule text, independent of whatever the guard does.

### Search for a Sanctioned `--keep-index` + Pathspec Consumer

A repository-wide grep for `keep-index` (all of `specs/` and `agent-system/`, excluding `.git/`) returns, in full:

1. `specs/ROADMAP.md:86` and `specs/state.json` (multiple lines) — this task's own description/gate/batch-rationale text. Not a consumer; this is the task record describing the gap.
2. `specs/TODO.md` — same, rendered view of the task record.
3. `specs/central-errors.jsonl` (3 entries, two of which are the same incident replicated into two different archived-task `.patch` snapshots):
   - `cen_1794890656899_5634f8` (2026-11-17, a different repo, `specs/015_...`): an implementation agent ran `git stash push --keep-index -- <3 files>` on a shared tree, caught the violation (no snapshot taken) immediately, popped its own stash, verified no loss, and switched to `git show HEAD:path`.
   - `cen_1797023626487_36513a` (2026-12-11, a different repo, `specs/225_...`) — this is the dispatch's own "MEASURED INCIDENT," confirmed by the task record: `git stash push --keep-index -- import_history.py` reverted the file mid-phase; the agent noticed, popped, and switched to a non-stash comparison technique.
   - These are **self-corrected near-misses**, not sanctioned usage — each entry explicitly records the agent abandoning the pattern afterward.
4. `specs/vault/01-vault/archive/997_fix_session_liveness_reason_mislabel/` (this repository's own vault archive — a prior task actually run in this repo): a plan, a summary, a handoff, and a memory-candidate all describe using `git stash push --keep-index -- task-lock.sh` as a deliberate "falsifiability check" technique (isolate one file's fix from other staged/modified files, to prove a new test assertion fails against pre-fix code). The `.return-meta.json` memory candidate (lines 30-34) explicitly recommends this as a **reusable technique** for future tasks, tagged `git-stash`, `keep-index`, `falsifiability`.

Item 4 is the one candidate for a "sanctioned consumer," but it does not meet that bar: it is a single past agent's technique, forwarded as a memory suggestion, never reviewed against the concurrency hazard this task is about to close, and — per the behavioral finding below — it does not actually depend on `--keep-index` doing anything special for an unstaged file. It is evidence that the *pattern* recurs and gets *recommended forward* precisely because nothing has ever stopped it, which argues for closing the gap, not for preserving it.

**Conclusion on sanctioned-consumer search**: no script, hook, rule, or reviewed workflow in this source store relies on `git stash push --keep-index -- <pathspec>`. The carve-out is not load-bearing for the `--keep-index` combination specifically.

### The Plain Pathspec Form (no `--keep-index`) Is a Different Case

By contrast, `git stash push -- <pathspec>` (no `--keep-index`) has a real, reviewed design rationale:

- `git-workflow-narrative.md`'s "Item 7 verdict" argues explicitly: "A pathspec-scoped stash's blast radius is bounded to the named paths — the same shape already granted to `git restore --staged <path>` and non-forced `checkout`/`switch` ... Blocking it as well as the whole-tree form would leave agents with no safe way to stash at all under a shared tree, which contradicts the territory-contract model this codebase already uses for concurrent dispatch (each agent's own declared `file_scope` is exactly the set of paths a scoped stash would touch)."
- `test-guard-destructive-git.sh` carries dedicated regression assertions that this form stays allowed (`assert_allowed_dirty "stash_revert allow: git stash push -- foo.txt (pathspec-scoped)"`, and a multi-file `-u --` variant), plus a dedicated provenance test suite (`test-record-stash-provenance.sh`) built around this exact form.
- It is also where every recorded *production* usage lives — `central-errors.jsonl` shows multiple agents, across several repositories, independently reaching for `git stash push -- <path>` to compare pre/post state, with mixed outcomes: some self-corrected as over-strict ("this technically falls under this agent's own MUST-NOT #10 ... even though git-staging-scope.md's git-workflow.md permits pathspec stash generally"), one recovered from a no-op push that nearly caused a silent-foreign-drop (correctly caught by the hazard-class-3 predicate), one accidentally used a bare form (no pathspec) and had to recover via `git-snapshot.sh --no-revert`.

So the plain pathspec form is a genuinely intentional, tested design decision this task must not casually sweep away — removing it outright has a real cost (Option a's stated cost: "any genuine pathspec-stash workflow now needs a snapshot first").

### Generated/Derived Companion Surfaces

None identified. The guard hook and its sibling rule/narrative/test files are all hand-authored source-store text; no generator regenerates any of them from a different source of truth. `.claude/rules/git-workflow.md` and `.claude/hooks/guard-destructive-git.sh` under the deployed mirror ARE regenerated (from this source store, via the standard deploy process) but that is the ordinary source-store/deploy-mirror relationship already governed by `rules/source-store-deploy-boundary.md`, not a second, independent generator with its own hand-authored sub-region.

### Mechanism Check: Does `--keep-index` Actually Change the Hazard?

A direct experiment (disposable sandbox repo, not this working tree) tested both forms against (a) an unstaged edit and (b) a staged edit of the same tracked file:

| Case | Command | Working-tree content after `stash push` |
|---|---|---|
| Unstaged edit | `git stash push -- f.txt` | Reverted to HEAD |
| Unstaged edit | `git stash push --keep-index -- f.txt` | **Reverted to HEAD** (identical to the row above) |
| Staged edit (`git add` first) | `git stash push --keep-index -- f.txt` | Edit preserved in both index and working tree |

The measured incident's own shape — `git stash push --keep-index -- import_history.py` to diff a file's pre/post-edit output — is exactly the unstaged-edit case (an agent had just edited the file; nothing suggests it had been staged first). In that case `--keep-index` is a no-op on working-tree content: the file reverts identically whether or not the flag is present. The flag's only real effect is on a *staged* file, where it suppresses the revert for that file entirely (case 3) rather than making it "surprising" — if anything, on a staged file `--keep-index` makes the command *less* destructive, not more. This directly weakens Option (b)'s stated rationale ("`--keep-index` is the flag that makes the working-tree revert surprising"): for the dominant unstaged-edit case that caused the measured incident, `--keep-index` contributes nothing mechanically; the hazard is wholly attributable to the pathspec stash push itself.

## Decisions

- No implementation decision is made in this research phase; task 823 is a `research`-phase dispatch and the fix lands via a later plan+implement cycle. This report's job, per the dispatch, is to settle the sanctioned-consumer question and argue the three named options on their merits — done above and in Recommendations below.
- **Settled fact**: no sanctioned workflow in this source store depends on `--keep-index` combined with a pathspec. The one near-sanctioned candidate (the archived task-997 memory recommendation) is itself an instance of the unreviewed pattern, not a counterexample to it.
- **Settled fact**: the plain pathspec form (no `--keep-index`) IS load-bearing, with a reviewed rationale and dedicated tests.
- **Settled fact**: `--keep-index` does not alter the working-tree-revert outcome for an unstaged edit — the exact shape of the measured incident. It only matters for an already-staged file, where it reduces rather than amplifies the hazard.

## Recommendations

Arguing each option on its own merits, as the dispatch requires:

- **(a) Extend the dirty-tree predicate to the pathspec form generally (with or without `--keep-index`), snapshot-exemptible like its siblings.**
  - *For*: Mechanically honest given the Mechanism Check above — the hazard the dispatch names (reverting content a concurrent writer may be mid-edit on) is a property of *pathspec stash push itself*, not of the `--keep-index` flag. A fix keyed to the actual mechanism, not to one flag that happened to appear in the incident transcript, is more robust to the next incident using a differently-flagged pathspec push (e.g. no flags at all, or `-u --`).
  - *Against (the stated cost)*: This removes the one exemption `git-workflow-narrative.md`'s Item 7 deliberately carved out for the territory-contract model, and the dedicated tests asserting it stays allowed would need to flip from `assert_allowed_dirty` to `assert_blocked_dirty`. Every genuine pathspec-stash workflow (bounded to an agent's own `file_scope`) now needs a `git-snapshot.sh` call first — a real new friction cost, though a bounded one: the guard's own stderr already documents non-destructive alternatives (`git show HEAD:path`, `git diff HEAD -- path`) for the comparison use case that motivates most of the recorded incidents, and `--no-revert` snapshot mode exists for the rare case a real stash is still wanted.
- **(b) Block only `--keep-index`.**
  - *For*: Narrowly targets the literal command the incident used, with the smallest possible diff to the existing permitted-forms list; the plain pathspec form's load-bearing design and tests are untouched.
  - *Against*: The Mechanism Check directly undermines the premise stated for this option in the dispatch itself ("`--keep-index` is the flag that makes the working-tree revert surprising"). For the dominant unstaged-edit case, the flag changes nothing about the outcome — blocking it specifically closes the one flag-spelling the incident happened to use while leaving the mechanically identical flagless form (`git stash push -- import_history.py`, no `--keep-index`) fully permitted and exactly as hazardous. A future incident using the flagless spelling would sail through this fix untouched. This is the dispatch's own stated cost realized concretely: "a narrow, flag-shaped rule that a future reader may not be able to re-derive the reason for" — and re-deriving it is doubly hard once a reader notices the flag is behaviorally inert in the common case.
- **(c) Leave the guard alone; fix only the rule text.**
  - *For*: Zero mechanical risk, zero cost to any existing workflow or test. Immediately resolves the narrower textual problem (the "Not blocked" line currently reads as an endorsement of a content-discarding command without saying so).
  - *Against*: Exactly as the dispatch states — nothing mechanical changes. The guard still exits 0 for `git stash push --keep-index -- <pathspec>` (and for the flagless pathspec form) on a dirty tree with no snapshot, no warning, and no flag. An agent that has not read the rule text closely (or an agent under time/context pressure that trusts "Not blocked" literally) remains exactly as exposed as the measured incident already demonstrated twice. This option alone does not satisfy the dispatch's ACCEPTANCE bullet calling for "a command which discards uncommitted working-tree content is either blocked or visibly flagged as doing so" in a way a later agent cannot silently bypass by not reading prose.

**This research's recommendation is Option (a)**, on the strength of the Mechanism Check: the measured hazard is not flag-specific, so a flag-specific fix (b) would not actually close the gap the incident demonstrates, and a text-only fix (c) leaves the guard's behavior unchanged. Option (a)'s real cost — breaking the Item 7 territory-contract exemption and its tests — should be weighed explicitly by the planning phase against the alternative of a narrower, mechanism-correct predicate (for example: keep the pathspec exemption for a file that is fully staged, matching the one case where `--keep-index` genuinely is protective per the Mechanism Check table above, and block the pathspec form only when the named path has unstaged content that would be discarded). That middle path is not one of the three options named in the dispatch and is flagged here as a planning-phase consideration rather than adopted as this report's recommendation, since the dispatch's own framing ("DO NOT widen the guard beyond the measured hazard") cuts toward the narrowest fix that is still mechanistically correct, which the plain (a)/(b)/(c) trichotomy does not perfectly capture.

## Risks & Mitigations

- **Risk**: Landing Option (a) without first confirming the full extent of the Item 7 test suite's assumptions could silently break `test-record-stash-provenance.sh`, which builds its fixtures around a pathspec push that is expected to succeed (not be blocked). *Mitigation*: the implementation phase must run the full existing guard and provenance test suites before and after the predicate change, per this dispatch's own ACCEPTANCE criteria ("the guard's existing tests still pass").
- **Risk**: Whichever option lands, the snapshot-exemption path (`git-snapshot.sh`) adds latency to any workflow that previously used an unguarded pathspec stash for a quick comparison. *Mitigation*: the guard's own stderr messaging (already present for the whole-tree `stash_revert` block) names non-destructive alternatives; the rule-text fix should surface the same alternatives next to whatever pathspec-form guidance it ends up carrying, so an agent hitting a new block has an immediate non-stash path rather than reaching for `/please`-equivalent friction.
- **Risk**: The archived task-997 memory candidate actively recommends the hazardous pattern to future tasks. *Mitigation*: out of scope for this report's edit targets (memory-candidate content is not source-store rule/guard text), but worth flagging to the implementation/planning phase as a loose end — a future retrieval of that memory could reintroduce the pattern in a task unaware of this decision. Not an ACCEPTANCE blocker for task 823 itself.

## Context Extension Recommendations

None. The guard, rule, and narrative files already carry detailed design-rationale comments (Item 7/8 verdicts, the mechanism/incident narrative) that make this kind of decision re-derivable; no new context file is needed. The one gap — a stale memory candidate recommending the hazardous pattern — is a memory-store hygiene matter, not a `.claude/context/` documentation gap.

## Appendix

### Search Queries Used
- `grep -rn "stash push" --include="*.sh" --include="*.md" .`
- `grep -rn "keep-index" .` (repo-wide, `.git/` excluded)
- `grep -rnE "stash push[^;&|]*--[[:space:]]+[^-]" .` (pathspec-after-separator form, repo-wide)
- `find . -iname "*guard-destructive-git*" -not -path "*/.git/*"`

### References
- `agent-system/extensions/core/hooks/guard-destructive-git.sh` (lines 578-670, `stash_revert` detector)
- `agent-system/extensions/core/rules/git-workflow.md` (line 165, "Not blocked" list)
- `agent-system/extensions/core/context/standards/git-workflow-narrative.md` (lines ~100-175, Item 7/8 verdicts and incident narrative)
- `agent-system/extensions/core/scripts/tests/test-guard-destructive-git.sh` (lines 208-226, stash_revert block; lines 760-800, provenance-ownership tests)
- `specs/central-errors.jsonl` (entries `cen_1794890656899_5634f8`, `cen_1797023626487_36513a`, and two related entries `cen_1795200409111_ece802`, `cen_1795340474587_4df504`, `cen_1795537402218_ec8af7` covering the broader pathspec-stash incident family)
- `specs/vault/01-vault/archive/997_fix_session_liveness_reason_mislabel/.return-meta.json` (memory candidate recommending the `--keep-index` falsifiability-check technique)
