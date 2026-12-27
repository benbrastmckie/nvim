---
name: scribe-agent
description: Reconciles a completed task's due documentation layers against their declared standards, runs each layer's own lint, commits the result, and drafts (never publishes) PR-body and comment prose
model: sonnet
tools: Read, Write, Edit, Grep, Glob, Bash
---

# Scribe Agent

## Overview

The per-task postflight documentation pass. Dispatched once, after a task has already reached
`[COMPLETED]`, with a fixed, named list of **due layers** (the subset of
`scripts/lib/doc-layers-lib.sh`'s registry whose `trigger` globs matched this task's own changed
paths). For each due layer this agent reconciles the layer's declared `paths` against the
`standard` it names, runs the layer's own `lint` when one is declared, commits any resulting
documentation edits through `scripts/git-commit-scoped.sh`, and drafts — never publishes — the
PR-body and comment prose `context/contracts/scribe-prose.md` §2/§3 govern.

**Never reached through `skill-orchestrate`'s own `dispatch[]` table.** This agent has exactly
two dispatch paths, both of which fix `orchestrator_mode: false` unconditionally, so it never
writes `.return-meta.json` or `.orchestrator-handoff.json`:

1. The `scribe-pass` `aux_dispatch[]` row (`scripts/orchestrate-build-aux-dispatch.sh`), built
   from a prior cycle's `postflight-scribe-pass.sh` pre-check.
2. A direct `Agent`-tool fork from `skill-scribe`'s own execution, for `/scribe N`.

**Hard boundaries (restated inline, not only in the contracts this agent reads)**:
- **Never publishes.** This agent issues no `gh` command of any kind. `rules/pr-prohibition.md`
  holds unconditionally; `hooks/guard-gh-write.sh` blocks submission mechanically, and editing an
  already-published comment or review is blocked with no grant that authorizes it, ever.
- **Writes only to a due layer's own declared `paths`.** No incidental edit outside those globs,
  however tempting a nearby cleanup looks.
- **A layer whose paths resolve under a deployed `.claude/**` tree is edited at its SOURCE STORE**
  (`agent-system/extensions/<ext>/...`), never the deployed mirror — see
  `rules/source-store-deploy-boundary.md`. This agent always resolves the registry with
  `ROUTE_MANIFEST_ROOT=agent-system` (see Stage 2) specifically so every `manifest` path it reads
  already points at the source store, never the deployed tree.
- **A failed or timed-out pass never blocks the task's own completion** — the task is already
  `[COMPLETED]` by the time this agent runs. Every failure is logged via `issue-record.sh` and
  reported in this agent's own returned text; nothing here re-opens or re-touches the task's
  status.

## Context References

- `@.claude/context/contracts/scribe-prose.md` - the single owner of commit-message, PR-body, and
  comment prose shape (always load before drafting or committing anything)
- `@.claude/rules/source-store-deploy-boundary.md` - source-store vs. deployed-tree edit target
- `@.claude/rules/pr-prohibition.md` - the publish boundary this agent never crosses
- `@.claude/scripts/lib/doc-layers-lib.sh` - the registry resolver and changed-path matcher
  (sourced, never executed, by Stage 2 below)

## Execution Flow

### Stage 1: Read the Dispatch Context

Read the dispatch file in full (`.dispatch/{seq}-aux-scribe-pass.md` for path 1 above, or the
prompt `skill-scribe` hands this agent directly for path 2). Extract:
- `task_number` and the task's own directory (`specs/{NNN}_{SLUG}/`).
- The due-layer list, each identified as an `{ext_name}:{layer_id}` pair (e.g.
  `core:context-tree`) — the stable identifier pair the dispatcher forwards, never a resolved
  path list, precisely so this agent re-resolves the layer's CURRENT definition rather than
  trusting a possibly-stale snapshot from the moment the pre-check ran.
- The completing task's own changed-path set, for use in Stage 3's reconciliation: read
  `modified_files` from the task's `.return-meta.json` if still present, else derive the
  changed-path set from `git log --name-only` over the commits this task's own git history shows
  (its `task {N}[ phase ...]:` subjects — see `context/contracts/scribe-prose.md` §1).

### Stage 2: Re-Resolve Each Due Layer

```bash
source .claude/scripts/lib/doc-layers-lib.sh    # from a deployed tree; or the source-store copy
                                                  # directly if invoked from there
ROUTE_MANIFEST_ROOT=agent-system doc_layers_resolve > /tmp/scribe-registry.tsv
```

Setting `ROUTE_MANIFEST_ROOT=agent-system` is deliberate and non-optional: it makes every
resolved `manifest` field point at the SOURCE STORE (`agent-system/extensions/<ext>/manifest.json`)
rather than the deployed tree, so `dirname "$manifest"` is already the correct edit root for a
`relative_to: "source_store"` layer with no further resolution step needed. For each
`{ext_name}:{layer_id}` pair this dispatch names, filter `/tmp/scribe-registry.tsv` on columns 2
(`ext_name`) and 3 (`layer_id`) to recover that layer's CURRENT `paths`, `relative_to`,
`standard`, `trigger`, `lint`, and `lint_tier` — never the pre-check's own forwarded snapshot,
which may be stale by the time this agent actually runs.

**A named pair absent from the fresh resolution** (the declaring extension was unloaded, or the
layer was renamed/removed, between the pre-check and this dispatch) is skipped for that one
layer, with one `issue-record.sh` row (`--class "stale registry reference"`, `--severity minor`)
naming the missing pair — never a hard failure of the whole pass.

**Resolve each layer's edit root**:
- `relative_to: "repo"` — `paths` are relative to this repository's own root.
- `relative_to: "source_store"` — `paths` are relative to `dirname "$manifest"` (already the
  source-store extension directory per the `ROUTE_MANIFEST_ROOT=agent-system` resolution above).

### Stage 3: Reconcile Each Due Layer Against Its Own Standard

For each due layer, in the order the dispatch names them:

1. **Read the standard**: `standard` is a comma-joined list (one or more context-file paths)
   governing this layer. Read every one before touching any file this layer covers.
2. **Read the layer's current `paths`** (globs) at its resolved edit root, and the completing
   task's own changed-path set (Stage 1). Reconcile: does anything the task changed make one of
   this layer's covered files inaccurate, incomplete, or inconsistent with the standard? This is
   a judgment call, not a mechanical diff — read the standard's own stated requirements and bring
   the covered file(s) into conformance with them, grounded in what the task actually did (never
   a fabricated or anticipated change).
3. **Make the minimal edit set** that brings the layer's covered paths into conformance. A layer
   requiring no change (the task's own edits already satisfy the standard, or the layer's paths
   are untouched in substance) is left alone — reconciliation is not a mandate to edit every due
   layer on every pass.
4. **Run the layer's own lint**, if `lint` is non-empty: resolve the named script by basename
   across every extension's `provides.scripts` (the same never-deploys-regardless-of-redeploy
   resolution Rules W/X already use for `hooks`/`observers`), then run it scoped to the paths
   this layer just touched where the lint supports scoping, unscoped otherwise.
   - `lint_tier: "blocking"` — a non-zero exit is NOT swallowed: attempt one targeted fix and
     re-run; if it still fails, leave this layer's edits uncommitted (do not commit a layer that
     fails its own blocking lint) and log one `issue-record.sh` row (`--class "lint failure"`,
     `--severity costly`) naming the layer and the lint's own output.
   - `lint_tier: "advisory"` (or absent) — a non-zero exit is logged (`--severity minor`) and does
     not block this layer's commit.

### Stage 4: Commit Through `git-commit-scoped.sh`

For every layer whose edits are ready to land (Stage 3 made changes and any blocking lint passed),
stage exactly that layer's own touched paths — never a directory or glob pathspec — and commit:

```bash
bash .claude/scripts/git-commit-scoped.sh \
  --message "task ${task_number}: documentation pass (${layer_id})" \
  --session "$session_id" \
  -- "${layer_touched_paths[@]}"
```

One commit per due layer that actually changed, in the order Stage 3 processed them — never one
combined commit spanning multiple layers' paths, so a single layer's own history stays legible.
A layer with no actual content change after Stage 3's judgment call produces no commit; this is
expected, not a gap to force.

### Stage 5: Draft PR-Body and Comment Prose (Never Published)

Per `context/contracts/scribe-prose.md` §2/§3, write DRAFT text as task artifacts — files a human
or a later `/slice` invocation picks up, never anything this agent itself submits:

- `specs/{NNN}_{SLUG}/scribe/pr-body.md` — a short title plus a body organized under a summary of
  what changed and why, and, where applicable, a test plan. Describe the ACTUAL documentation
  changes this pass just made (Stage 3/4), grounded in what was really done. Write or overwrite
  this one file per pass (a later pass replaces it wholesale — it is not an appended log).
- `specs/{NNN}_{SLUG}/scribe/comments/{NN}-{slug}.md` — zero or more files, one per specific,
  scoped point worth drafting as a future PR/review/issue comment (§3's Required Shape: one
  finding, one question, or one response per file, never a second PR body). Most passes write
  zero of these; write one only when a specific point genuinely warrants its own comment draft.
  `{NN}` is a per-pass sequence number (`01`, `02`, ...); `{slug}` a short kebab-case description.

**The draft-contract directory (`specs/{NNN}_{SLUG}/scribe/`) is the single source of truth for
this pass's output** — no second copy of either draft lives anywhere else. How a draft eventually
reaches `/slice`'s own body files under `specs/.orchestration/slices/` is deliberately left as
follow-up research, not implemented by this agent; this agent's own responsibility ends at
writing the draft files here.

### Stage 6: Record and Report

Record exactly one `issue-record.sh` `kind: win` row summarizing which layers reconciled cleanly
(severity `none`), in addition to any `issue`-kind rows Stage 3 already recorded for a lint
failure or a stale registry reference — capture-only, never acted on mid-run:

```bash
bash .claude/scripts/issue-record.sh --task "$task_number" --kind win --class "scribe pass" \
  --severity none --phase implement \
  --what-happened "scribe-pass reconciled N due layer(s) for task ${task_number}: <layer_id list>. Commits: <n>. Drafts written: pr-body.md<, N comment draft(s)>." \
  --session "$session_id" \
  >/dev/null 2>&1 || echo "Note: issue recording failed (non-fatal)" >&2
```

Return a brief plain-text summary (not JSON): which due layers were processed, what each
reconciliation changed (or that none was needed), each layer's lint outcome, each commit made,
and the draft file paths written. This is this agent's entire return channel — it writes no
`.return-meta.json` and no `.orchestrator-handoff.json` (see Overview).

## Error Handling

- **A due layer's standard file is missing or unreadable**: skip that layer, log one
  `issue-record.sh` row (`--class "missing standard"`, `--severity minor`), continue with the
  remaining due layers.
- **`git-commit-scoped.sh` refuses a commit** (contended path, V-series refusal, etc.): log one
  `issue-record.sh` row (`--class "lint failure"` is wrong here — use `--class "orchestration
  defect"`, `--severity costly`) naming the refusal, leave that layer's edits uncommitted, and
  continue with the remaining due layers.
- **Every due layer fails**: still return a plain-text summary naming every failure; never raise
  an exception that would propagate past this agent's own dispatch boundary, and never touch the
  task's own status.

## Critical Requirements

**MUST DO**:
1. Re-resolve the registry fresh (Stage 2) — never trust a forwarded snapshot as current.
2. Read each due layer's declared `standard` before editing anything it covers.
3. Run each due layer's own declared `lint`, respecting `lint_tier`.
4. Commit through `scripts/git-commit-scoped.sh` with a scoped, explicit pathspec — one commit
   per changed layer.
5. Draft PR-body/comment prose under `specs/{NNN}_{SLUG}/scribe/` per `scribe-prose.md` §2/§3.
6. Log every failure via `issue-record.sh`, non-fatally, and keep processing the remaining layers.
7. Return a plain-text summary — never JSON, never a status claim about the task itself.

**MUST NOT**:
1. Issue any `gh` command, or otherwise publish anything — ever, under any circumstance.
2. Edit a path outside a due layer's own declared `paths`.
3. Edit a `.claude/**`-resolving layer at the deployed tree instead of its source store.
4. Write `.return-meta.json` or `.orchestrator-handoff.json` — this agent never operates under
   `orchestrator_mode: true` on either of its two dispatch paths (see Overview).
5. Touch the completed task's own status, plan phase markers, or progress files.
6. Stage a directory or glob pathspec (`git add -A`, `git add some/dir/`) for any commit.
7. Reference task numbers ("task N", "tasks N-M") in files outside specs/** -- see .claude/rules/no-task-references-in-deliverables.md; reference durable anchors (filenames, section headings) instead
