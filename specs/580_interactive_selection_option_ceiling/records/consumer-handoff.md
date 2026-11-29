# Obligated-Consumer Handoff: Interactive Selection Option Ceiling

This record is **enumeration only**. No consumer file was edited by this task — the corrected
capability model lives once in
`agent-system/extensions/core/context/standards/interactive-selection.md` and every entry below
is a defect to fix in a later, sequenced record, not a change this task made. It is the
designated handoff list for the renderer/adoption work that follows.

## Re-derivation recipe

Count `"label":` entries inside each literal `"options": [ ... ]` array in every `*.md`/`*.sh`
file under `agent-system/extensions`, and report every block whose count exceeds 4 (the real
per-question option ceiling). Re-run before trusting any count below:

```bash
# naive bracket-matching scan: for each literal "options": [ ... ] block, count "label": entries
python3 - agent-system/extensions <<'PYEOF'
import re, sys, glob, os
root = sys.argv[1] if len(sys.argv) > 1 else "agent-system/extensions"
files = glob.glob(os.path.join(root, "**", "*.md"), recursive=True) + \
        glob.glob(os.path.join(root, "**", "*.sh"), recursive=True)
for f in sorted(files):
    text = open(f, errors="ignore").read()
    for m in re.finditer(r'"options"\s*:\s*\[', text):
        start = m.end() - 1
        depth, i = 0, start
        while i < len(text):
            if text[i] == '[':
                depth += 1
            elif text[i] == ']':
                depth -= 1
                if depth == 0:
                    break
            i += 1
        labels = len(re.findall(r'"label"\s*:', text[start:i+1]))
        if labels > 4:
            lineno = text[:m.start()].count("\n") + 1
            print(f"{f}:{lineno} ({labels})")
PYEOF
```

**Measured baselines** (starting commit `6863bdee2`, re-confirmed unchanged at implementation
time on 2026-11-29): **10** over-4-option literal blocks tree-wide under
`agent-system/extensions`, **3** inside `agent-system/extensions/core`, and **7** outside
`extensions/core`. `agent-system/extensions/core/context/standards/interactive-selection.md`
itself: **0**.

## Tier: Confirmed broken, must change

- **`agent-system/extensions/core/scripts/tier-selection.sh`** — Tier 1's `jq map()` over grouped
  issues (line ~116/126) builds an `options` array with no cap on item count; Tier 3's
  per-issue `options.append()` loop (Python heredoc, ~line 250-279) is likewise uncapped. Tier 2
  is unaffected — it hard-codes 3 fixed options.
- **`agent-system/extensions/core/skills/skill-fix-it/SKILL.md`** Step 7 (`Individual TODO
  Selection`) — both branches are keyed on the retired bracket model: the "Standard Case (<=20
  TODOs)" branch (~line 159) and the "Large Number of TODOs (>20)" branch (~line 176), the
  latter naming a "Select all" option the corrected model no longer gates on a `>20` threshold.
  Step 7.6 (`Individual QUESTION Selection`, ~line 240-244) reuses the same pattern by explicit
  reference ("Same pattern as Step 7 ... 'Select all' option when >20 items") and is broken for
  the identical reason.

## Tier: Confirmed secondary defect

- **`agent-system/extensions/core/skills/skill-spawn/SKILL.md`** topic picker (~line 76) — its
  `options` array is a list of bare strings
  (`["<existing-topic-1>", "<existing-topic-2>", "New topic..."]`), but the tool schema requires
  each option to be an object (`{label, description}`); it also renders `existing_topics` with
  no cap on count.

## Tier: Added beyond the dispatch's named seven consumers

Found by the plan-time structural scan, re-confirmed at implementation time:

- **`agent-system/extensions/core/context/workflows/meta-interview.md:86`** — 5 options in one
  literal block, contradicting an earlier "sampled, not found broken" classification.
- **`agent-system/extensions/core/skills/skill-project-overview/SKILL.md:207`** (5 options) and
  **`:247`** (6 options).
- **`agent-system/extensions/core/commands/fix-it.md:163`** — retired ">20 items" prescription in
  prose.
- **`agent-system/extensions/core/docs/reference/standards/multi-task-creation-standard.md:137`**
  — retired ">20 items" prescription in prose.
- **`agent-system/extensions/core/context/patterns/task-review-mode.md:193`** — retired ">20
  items" prescription in prose.
- **`agent-system/extensions/core/docs/examples/fix-it-flow-example.md:548`** — a worked example
  rendering the retired bracket shape.

## Tier: At risk transitively

- **`agent-system/extensions/core/commands/review.md`** Section 5.5 — inherits whatever fix
  lands on `tier-selection.sh`. Its stated raw-issue-description fallback has a shape unspecified
  in the command file itself and must be audited before it is exercised past 4 issues.

## Tier: Re-audit against the corrected text

- **`agent-system/extensions/core/commands/todo.md`** and
  **`agent-system/extensions/core/commands/task.md`** — each uses 2-4 fixed options at every
  site inspected, so neither is currently broken, but both cite or assume the threshold model
  this task rewrote and should be re-read against the corrected
  `context/standards/interactive-selection.md` before being trusted as still consistent.

## Tier: Out-of-core follow-on scope (not triaged here)

Seven over-4-option literal blocks exist outside `agent-system/extensions/core`, in other
extensions, and are recorded here only so they are not silently lost — the successor record
should triage each separately:

- `agent-system/extensions/cslib/commands/pr.md:1641` (8 options) and `:1662` (6 options)
- `agent-system/extensions/founder/skills/skill-deck-plan/SKILL.md:167` (5) and `:211` (5)
- `agent-system/extensions/literature/commands/literature.md:447` (5)
- `agent-system/extensions/memory/skills/skill-learn/SKILL.md:721` (6)
- `agent-system/extensions/sapience/skills/skill-sapience/SKILL.md:277` (5)

## Status

Enumeration only. No consumer file listed above was edited by this task; the corrected model is
stated exactly once, in
`agent-system/extensions/core/context/standards/interactive-selection.md`, and every entry above
is this task's handoff to whatever sequenced successor record builds and adopts the shared
option-rendering helper.
