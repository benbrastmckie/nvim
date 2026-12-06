# Research Report: Task #771

**Task**: 771 - Rule on code-reviewer-agent's tool contract, prose versus frontmatter
**Started**: 2026-12-06T04:23:54Z
**Completed**: 2026-12-06T04:50:00Z
**Effort**: small
**Dependencies**: None
**Sources/Inputs**: Codebase (agent-system/extensions/core/agents/, docs/reference/standards/,
docs/templates/, context/templates/, scripts/lint/, commands/review.md, git/commands/slice.md)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **Ruling: NARROW the frontmatter, not widen the body.** Add `tools: Read, Glob, Grep` to
  `code-reviewer-agent.md`'s frontmatter so it matches the agent's own documented "## Allowed
  Tools" section exactly, rather than rewriting that section to describe the inherited "All
  tools" default.
- The measured silent-drop trap (`AskUserQuestion` dropped even when explicitly named in an
  allowlist) does not block this narrowing: `code-reviewer-agent.md` has no `AskUserQuestion`
  dependency and no write-surface dependency of any kind — it is documented, independently and
  convergently, as a pure read-and-return-text agent in four separate places in the codebase
  (its own body, `scout-agent.md`, `git/commands/slice.md`, and `scripts/lint/lint-agent-contracts.sh`'s
  Check F exclusion-rationale comment).
- The canonical agent-authoring template (`docs/templates/agent-template.md`) uses `tools: Read,
  Glob, Grep` as its own worked frontmatter example — the literal value this ruling adds. This
  is strong independent evidence that the omission on `code-reviewer-agent.md` is a drafting
  miss relative to house convention, not a deliberate choice to leave it broad.
- Lint (`lint-agent-contracts.sh` Check A) already supports the `tools:` key and imposes no
  value-format constraint beyond key-name validity; adding this line does not require any lint
  script change and does not disturb Check F's existing exclusion-array entry for this file
  (that entry concerns `.return-meta.json`/artifacts-template presence, an orthogonal axis).
- Blast radius is currently zero either way (nothing dispatches this `subagent_type` today), so
  this is a latent-contract correction, not a live behavior change for any current caller.

## Context & Scope

Task 771 asks for a ruling, not a mechanical edit: `agent-system/extensions/core/agents/code-reviewer-agent.md`
carries frontmatter `name`, `description`, `model: sonnet` and **no** `tools:` key, which per
`agent-frontmatter-standard.md`'s measured "Tool Withholding from Dispatched Subagents" section
means it inherits the full default tool set ("All tools" — confirmed directly against this
session's own Agent-tool listing: `code-reviewer-agent: ... (Tools: All tools)`). Its own body,
under `## Allowed Tools`, documents only three tools: Read, Glob, Grep. Sibling agents in the
same directory (`scout-agent`, `spawn-agent`, `roadmap-agent`) all declare `tools:` explicitly,
making the omission here an outlier rather than house style.

The dispatch explicitly warns against treating "add a `tools:` key" as automatically correct:
`agent-frontmatter-standard.md` records a measured case (`literature-agent`'s declared
`AskUserQuestion`) where an explicit `tools:` allowlist **silently dropped** a named tool, and
`ToolSearch` — the one mechanism that could let an agent discover a missing grant from the
inside — is itself withheld from every dispatched subagent. So narrowing is only safe if it can
be confirmed, from *outside* the agent (since the agent cannot self-diagnose), that the
documented three-tool set is actually sufficient for everything the agent is specified to do.
This report's job was to make exactly that external confirmation and record the resulting
ruling; the scope explicitly excludes editing the source-store file itself (that is plan/implement
work) and excludes auditing or widening the blast radius beyond this one agent's tool contract
(e.g., `meta-builder-agent.md` has an analogous but out-of-scope mismatch — see Findings below).

## Findings

### Codebase Patterns

- **Sibling agents all declare `tools:` explicitly.** `scout-agent.md`: `tools: Read, Grep,
  Glob, Bash`. `spawn-agent.md`: `tools: Read, Write, Glob, Grep, Bash(jq:*)`.
  `roadmap-agent.md`: `tools: Read, Write, Edit, Bash`. All three match their own documented
  behavior and body content.
- **Seven agent files under `agent-system/extensions/core/agents/` lack a `tools:` key**:
  `code-reviewer-agent.md`, `general-implementation-agent.md`, `general-research-agent.md`,
  `meta-builder-agent.md`, `planner-agent.md`, `reviser-agent.md`, plus the non-dispatchable
  `README.md`. Of the dispatchable five, four (`general-implementation-agent`,
  `general-research-agent`, `planner-agent`, `reviser-agent`) have **no** `## Allowed Tools`
  body section at all — they are genuinely broad-purpose, multi-tool worker agents by design,
  and the absence of a documented narrow set is consistent with their inherited broad grant.
  `meta-builder-agent.md` is a second, narrower case of the same prose/frontmatter mismatch this
  task is about (body documents Read/Write/Edit/Glob/Grep/Bash, frontmatter omits `tools:`, so
  it too runs with "All tools" rather than the documented set) — flagged here as a related
  finding but explicitly **out of this task's scope**, which names only `code-reviewer-agent.md`.
  `code-reviewer-agent.md` is the sharpest case: its documented set (three read-only tools) is
  the narrowest of any agent in the directory, and the gap between documented and inherited
  grant is consequently the widest.
- **Convergent independent evidence that `code-reviewer-agent` is designed to be read-only and
  console-only** (no write surface dependency anywhere):
  - Its own `## Return Format` section: "Return brief summary (3-5 bullet points)" — no file
    output.
  - `scout-agent.md` line 117 cites it directly: "the same console-only shape
    `code-reviewer-agent.md` already uses for its own return."
  - `git/commands/slice.md` (STEP 2.5, in-command review) cites `code-reviewer-agent.md` **by
    name only**, for its severity vocabulary and output shape, while deliberately dispatching no
    subagent at all (`commands/slice.md`'s `allowed-tools` line is asserted, twice and
    independently, to carry neither `Agent` nor `Skill`).
  - `scripts/lint/lint-agent-contracts.sh`'s Check F exclusion-array comment independently
    states, as an already-settled fact (not something this task discovered): "core/agents/code-reviewer-agent.md:
    console-only bullet-summary return, no file-based metadata exchange anywhere in the file."
- **The canonical agent template uses this exact value as its worked example.**
  `docs/templates/agent-template.md`'s "Frontmatter Fields" section: "`tools` (comma-separated
  allowlist, e.g. `tools: Read, Glob, Grep` — ...)". This is the literal three-tool, same-order
  value `code-reviewer-agent.md`'s own body already documents — independent evidence the
  original omission was a miss relative to the documented default pattern, not a deliberate
  choice.
- **Nothing currently dispatches `code-reviewer-agent` as a subagent** (confirmed, not merely
  carried over from the task description): `grep -rln "code-reviewer-agent"` across
  `agent-system/` turns up only prose citations (`scout-agent.md`, `slice.md`,
  `agent-frontmatter-standard.md`, README/manifest/index entries, lint scripts/tests) — no
  `Agent(` call or `subagent_type: code-reviewer-agent` dispatch site anywhere.
  `commands/review.md` was checked directly and dispatches only `scout-agent`
  (`subagent_type: scout-agent`); it never references `code-reviewer-agent`. Note:
  `merge-sources/claudemd.md`'s routing table row ("`/review` | (direct execution) —
  code-reviewer-agent; scout-agent (brief)") is therefore itself stale against the live
  `commands/review.md` body — a separate, unrelated documentation drift noted here for
  completeness but explicitly out of this task's scope.
- **Lint has no obstacle to the narrowing fix.** `lint-agent-contracts.sh`'s Check A
  (`SUPPORTED_KEYS`) already includes `tools` as a valid frontmatter key; it checks key presence
  and key-name validity only, with no constraint on value contents. Check A would pass
  unchanged with `tools: Read, Glob, Grep` added. Check F's `EXCLUDED_ARTIFACTS_TEMPLATE_RELATIVE_PATHS`
  entry for `code-reviewer-agent.md` concerns `.return-meta.json`/artifacts-template presence —
  an orthogonal contract, unaffected by the `tools:` key. The Check-J fixture in
  `test-lint-agent-contracts.sh` that stands in for this file also carries no `tools:` line in
  either direction, so adding the key to the real file does not interact with that fixture.

### External Resources

Not applicable — this is a pure in-repo documentation/frontmatter-contract question with no
external API or library dependency; no web research was needed or performed.

### Generated/Derived Companion Surfaces

None identified. `code-reviewer-agent.md` under `agent-system/extensions/core/agents/` is the
source-of-truth file; the only companion surface is the deployed mirror under `.claude/agents/`
(produced by `deploy-headless.sh`), which is a disposable deploy artifact regenerated wholesale
on redeploy, not a hand-authored or partially-hand-authored derivative — no sub-region of it
survives regeneration. No test fixture, generated index, or lint allowlist encodes this file's
`tools:` value (Check A's `SUPPORTED_KEYS` is a fixed key-name set, not a per-file value mirror),
so adding the key forces no companion-surface regeneration beyond the ordinary redeploy this
task's description already calls for.

## Recommendations

- **Add `tools: Read, Glob, Grep` to `code-reviewer-agent.md`'s frontmatter**, placed after
  `description` and before `model` to match the field ordering convention visible in
  `scout-agent.md`/`spawn-agent.md` (`name`, `description`, `tools`, `model` — note
  `spawn-agent.md` places `model` before `tools`, so ordering is not fully uniform across
  siblings; either position is acceptable, but matching the majority pattern is preferred).
  Leave the existing `## Allowed Tools` body section exactly as-is — it already states the
  correct contract and needs no wording change once the frontmatter matches it.
- **Record the "why neither trap applies" reasoning directly in the agent file**, not only in
  this report, so a future reader of `code-reviewer-agent.md` sees the ruling without needing to
  find this task's artifacts (durable per `no-task-references-in-deliverables.md` /
  `no-record-versioning-in-deliverables.md` — cite the convergent evidence sources above by
  filename, never by task number or draft-history framing). A short note under the existing
  "## Allowed Tools" heading, naming that this agent is console-only with no write-surface
  dependency (citing `scout-agent.md`'s and `lint-agent-contracts.sh`'s independent
  confirmations by filename) is sufficient; it does not need to restate the full investigation.
- **Do not widen the body section to document "All tools."** No evidence anywhere in the
  codebase supports this agent genuinely needing Write, Edit, or Bash: every cross-reference to
  it (its own Return Format, `scout-agent.md`, `slice.md`, the lint script's own settled
  classification) independently converges on read-only/console-only. Widening would also
  contradict the canonical template's own worked example value for exactly this kind of agent.
- **Leave `meta-builder-agent.md`'s analogous mismatch alone for this task.** It is real (see
  Findings) but is not the file this task's description names, and fixing it would require its
  own independent confirmation that its documented six-tool set (Read, Write, Edit, Glob, Grep,
  Bash) is complete — a different, larger investigation than this one. Flagging it here (and,
  if desired, as a follow-up task) is the appropriate scope boundary rather than silently
  expanding this task's edit surface.
- **Verification after the frontmatter edit lands** (plan/implement phase, not this research
  phase): re-run `lint-agent-contracts.sh` (expect unchanged pass — Check A has no new failure
  mode here); confirm the frontmatter's `tools:` value and the body's `## Allowed Tools` list
  state the identical three tools in the identical reading; redeploy via
  `deploy-headless.sh` per the dispatch's SOURCE STORE note, with the bounded-wait idiom
  (`timeout 540 bash .claude/scripts/deploy-headless.sh`) the dispatch's deploy-freshness-context
  block requires.

## Decisions

- **Ruling**: Narrow the frontmatter (add `tools: Read, Glob, Grep`) rather than widen the body
  section. Made during this research phase because the evidence needed to confirm "no hidden
  write-surface dependency" (the condition the dispatch's WEIGH HONESTLY paragraph sets as the
  precondition for narrowing) is exactly the kind of convergent cross-file documentation search
  a research pass is positioned to do, and because the dispatch explicitly frames this as "RULE
  between" two options rather than asking only for fact-gathering.
  - **Confidence**: measured, not speculative — the "no write-surface dependency" claim rests
    on four independent, pre-existing textual confirmations (listed under Findings) rather than
    on inference from the body's checklist content alone, so it does not trip the same silent-drop
    hazard the dispatch warns about: the hazard is un-recoverable *from inside the agent*, but
    this confirmation was made entirely from *outside* it, by reading the converging sources, which is
    exactly the recovery path the hazard note itself prescribes.
  - **Scope boundary decision**: the analogous `meta-builder-agent.md` mismatch is recorded as a
    finding but deliberately not ruled on or fixed here, since task 771 names only
    `code-reviewer-agent.md` and the dispatch's "VERIFY" clause is scoped to "the agent" (singular).

## Risks & Mitigations

- **Risk**: a future need for `code-reviewer-agent` to write a review artifact (e.g. if
  `commands/review.md` or `slice.md` is later changed to actually dispatch it with a file-output
  requirement) would require re-opening this ruling and re-adding a tool. **Mitigation**: none
  needed now — the dispatch's own "CURRENT BLAST RADIUS" framing already treats this as
  currently-latent and acceptable; any future caller change would itself need to update this
  agent's frontmatter and body together, which is a normal, visible edit (not a silent drop),
  and the lint script's Check A/F would immediately flag a mismatch if the two drifted apart
  again.
- **Risk**: the per-field ordering convention across sibling agents is not fully uniform
  (`spawn-agent.md` places `model` before `tools`; `scout-agent.md` places `tools` before
  `model`), so there is no single "correct" position to enforce mechanically. **Mitigation**:
  not a functional risk — frontmatter is parsed as a YAML object, not positionally — flagged
  only so the implementer does not treat ordering as load-bearing.
- **Risk**: `merge-sources/claudemd.md`'s stale `/review` routing-table row (claims
  `code-reviewer-agent` is dispatched by `/review`, which is false against the live
  `commands/review.md` body) could mislead a future reader into assuming this task's ruling
  interacts with an active caller. **Mitigation**: documented here as a separate, unrelated
  drift; no action taken on it in this task, consistent with the scope boundary above.

## Context Extension Recommendations

none

## Appendix

- Search queries / commands used:
  - `grep -n '^tools:' agent-system/extensions/core/agents/*.md` (sibling frontmatter survey)
  - `for f in agent-system/extensions/core/agents/*.md; do grep -q '^tools:' "$f" || echo "$f"; done`
    (find every agent lacking the key)
  - `grep -rln "code-reviewer-agent" agent-system/` (full blast-radius sweep)
  - `grep -n "code-reviewer-agent\|Agent(\|subagent_type" agent-system/extensions/core/commands/review.md`
    (confirm `/review` does not dispatch this agent)
  - Direct read of `agent-system/extensions/core/docs/reference/standards/agent-frontmatter-standard.md`'s
    "Tool Withholding from Dispatched Subagents" section (the measured silent-drop evidence)
  - Direct read of `agent-system/extensions/core/docs/templates/agent-template.md` and
    `context/templates/agent-template.md` (canonical `tools:` example value)
  - Direct read of `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` Check A
    (`SUPPORTED_KEYS`) and the Check F exclusion-array comment block
  - Live Agent-tool listing in this session's own system-reminder, confirming
    `code-reviewer-agent: ... (Tools: All tools)` as the currently-inherited runtime grant
- References: `agent-system/extensions/core/agents/code-reviewer-agent.md`,
  `agent-system/extensions/core/agents/scout-agent.md`,
  `agent-system/extensions/git/commands/slice.md`,
  `agent-system/extensions/core/docs/reference/standards/agent-frontmatter-standard.md`,
  `agent-system/extensions/core/docs/templates/agent-template.md`,
  `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh`
