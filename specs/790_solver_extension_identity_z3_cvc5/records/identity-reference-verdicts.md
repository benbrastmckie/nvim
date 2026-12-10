# Identity Reference Verdicts: z3 -> solver Rename

Live census, re-derived case-insensitively against this task's own HEAD:

```
git grep -li 'z3' -- 'agent-system/' | grep -v '^agent-system/extensions/z3/'
```

Live count: **37** content-matching files outside `agent-system/extensions/z3/`, confirming the
plan's Premise Re-Validation figure (a correction of the case-sensitive 36 the task description
and the research report carried). One additional filename-only match exists, invisible to any
content grep:

```
git ls-files 'agent-system/*' | grep -i z3 | grep -v '^agent-system/extensions/z3/'
```
-> `agent-system/extensions/core/scripts/lint/collapsed-blocks/row7-z3-skills-skill-z3-implementation-SKILL.txt`

Every file below carries exactly one of four verdicts: `identity`, `library`, `unrelated`, or
`out-of-scope-identity`. No global substitution is ever run against the tree; each row is edited
individually in the phase named under "Owning phase".

## identity (25 files -- Phase 5)

| Path | Occurrence quoted | Replacement |
|---|---|---|
| `agent-system/extensions/README.md` | `\| z3 \| z3 \| Z3 SMT solver \| [README](z3/README.md) \|` | catalog row becomes `solver`, description names both backends, link to `solver/README.md` |
| `agent-system/extensions/approvals/README.md` | "a utility extension with a command but no routing is `z3`/`formal`'s minimal shape" | `z3` -> `solver` in the identifier only; underlying claim left (see Follow-ups) |
| `agent-system/extensions/core/agents/roadmap-agent.md` | "(`lean4`, `z3`)" formal-verification-type list | `z3` -> `solver` |
| `agent-system/extensions/core/context/contracts/anti-analysis.md` | "**z3**: H2 applies with a satisfying-assignment bar ..." | `z3` -> `solver` |
| `agent-system/extensions/core/context/contracts/modified-files-bullet.md` | `` `agent-system/extensions/z3/agents/z3-implementation-agent.md` `` | path -> `agent-system/extensions/solver/agents/solver-implementation-agent.md` |
| `agent-system/extensions/core/context/contracts/no-task-references-bullet.md` | "... typst, web, z3, and any" enumeration | `z3` -> `solver` |
| `agent-system/extensions/core/context/contracts/plan-status-ownership.md` | `z3/agents/z3-implementation-agent.md` | path -> `solver/agents/solver-implementation-agent.md` |
| `agent-system/extensions/core/context/contracts/wrap-up.md` | "**z3**: handoff JSON includes `assertion_inventory` ..." | `z3` -> `solver` |
| `agent-system/extensions/core/context/guides/hard-mode-routing.md` | "(lean4, z3) requiring faithful transcription" | `z3` -> `solver` |
| `agent-system/extensions/core/context/patterns/skill-lifecycle.md` | "z3, python, web, email, epidemiology, founder, present, etc." | `z3` -> `solver` |
| `agent-system/extensions/core/context/patterns/telemetry-meta-submode.md` | "...nvm,present,python,slidev,typst,web,z3}/" enumeration | `z3` -> `solver` |
| `agent-system/extensions/core/context/routing.md` | `\| z3 \| skill-z3-research \| skill-z3-implementation \|` | row -> `solver \| skill-solver-research \| skill-solver-implementation` |
| `agent-system/extensions/core/context/standards/git-staging-scope.md` | "web, python, z3, cslib, epidemiology, founder, nvim and others" | `z3` -> `solver` |
| `agent-system/extensions/core/docs/docs-README.md` | "(lean, latex, typst, python, nix, web, z3, epidemiology, formal, and others)" | `z3` -> `solver` |
| `agent-system/extensions/core/docs/guides/creating-extensions.md` | two sites: "Adding support for a specialized tool (Lean, Z3, Typst)" and "simple extensions (latex, python, typst, z3)" | `Z3`/`z3` -> `Solver`/`solver` at both sites |
| `agent-system/extensions/core/index-entries.json` | `"z3-implementation-agent"` in a `load_when.agents` array | -> `"solver-implementation-agent"` |
| `agent-system/extensions/core/merge-sources/claudemd.md` | "(lean4, latex, typst, python, nix, web, z3, epi, formal, founder, present, etc.)" | `z3` -> `solver` |
| `agent-system/extensions/core/scripts/assess-repo-health.sh` | `# Lean, Nix, LaTeX, Z3, web` (line 20, missed by the case-sensitive census) | `Z3` -> `Solver` |
| `agent-system/extensions/core/scripts/generate-context-line-counts.sh` | header comment: "for six extensions (cslib, latex, lean, python, typst, z3) the `line_count` key is absent" | drop the `z3` member and adjust the stated count (measured false: `project/z3/domain/z3-api.md` already carries `line_count: 107`) |
| `agent-system/extensions/core/scripts/install-extension.sh` | `#   bash .claude/scripts/install-extension.sh .claude/extensions/z3` and "(z3, python, formal)" comment | `z3` -> `solver` at both sites |
| `agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh` | `"agent-system/extensions/z3/index-entries.json"` | -> `"agent-system/extensions/solver/index-entries.json"` |
| `agent-system/extensions/core/scripts/lib/extension-install-lib.sh` | `echo "Example: $script_name .claude/extensions/z3"` | `z3` -> `solver` |
| `agent-system/extensions/core/scripts/lib/task-type-detect.sh` | `"z3\|z3,smt,solver,constraint"` weak-signal row | key `z3` -> `solver`; keyword list reconsidered (drop redundant self-reference, keep smt/constraint signal words) |
| `agent-system/extensions/core/scripts/uninstall-extension.sh` | `#   bash .claude/scripts/uninstall-extension.sh .claude/extensions/z3` | `z3` -> `solver` |
| `agent-system/extensions/core/templates/extension-readme-template.md` | "Simple extensions (e.g., latex, python, typst, z3) typically ..." | `z3` -> `solver` |

## identity (6 files/occurrences -- Phase 6, agent-contract lint triad + collapsed-blocks)

| Path | Occurrence quoted | Replacement |
|---|---|---|
| `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` | six curated-array entries: lines 341, 716, 785, 869, 1265 = `"z3/agents/z3-implementation-agent.md"`; line 1525 = `"z3/agents/z3-research-agent.md"` | all six -> `solver/agents/solver-implementation-agent.md` / `solver/agents/solver-research-agent.md` (path values only; contract-bullet content untouched, owned by two other open records) |
| `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` | fixture-creation `mkdir -p "$WORKDIR/agent-system/extensions/z3/agents"`, heredoc fixture path, frontmatter, in-scope array, every `grep -qF`/message naming the literal path | every site renamed in lockstep with the lint script |
| `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts-heartbeat.sh` | array entry near line 79 (`HEARTBEAT_ADOPTION_MIGRATION_INVENTORY_DATED_20261008`), awk patch regex near line 193, two post-patch guard greps, assertion messages | every site renamed; array is a LIVE path-key list despite its dated name |
| `agent-system/extensions/core/scripts/lint/collapsed-blocks/registry.tsv` | row, column 3 = `agent-system/extensions/z3/skills/skill-z3-implementation/SKILL.md`, column 4 = `row7-z3-skills-skill-z3-implementation-SKILL.txt` | column 3 -> `agent-system/extensions/solver/skills/skill-solver-implementation/SKILL.md`; column 4 -> `row7-solver-skills-skill-solver-implementation-SKILL.txt` |
| `agent-system/extensions/core/scripts/lint/collapsed-blocks/row7-z3-skills-skill-z3-implementation-SKILL.txt` (filename-only match) | filename carries `z3` twice; body is generic boilerplate (confirmed by reading it — a postflight-tool-restrictions excerpt, no z3-specific content) | `git mv` to `row7-solver-skills-skill-solver-implementation-SKILL.txt`; body unchanged |
| `agent-system/extensions/core/manifest.json` | `"lint/collapsed-blocks/row7-z3-skills-skill-z3-implementation-SKILL.txt"` in a `provides` entry | -> `"lint/collapsed-blocks/row7-solver-skills-skill-solver-implementation-SKILL.txt"` |

Total identity files: 25 (Phase 5) + 6 (Phase 6, counting the renamed fixture once) = **31**, plus
the extension's own 14 files renamed in Phase 2 = 45 files carrying a landed identity edit.

## library (4 files -- left untouched)

| Path | Occurrence quoted | Why untouched |
|---|---|---|
| `agent-system/extensions/python/context/project/python/domain/model-checker-api.md` | "Z3 utilities and helpers", "`z3_helpers.py`", "## Z3 Utilities" | Describes the ModelChecker's own use of the Z3 solver LIBRARY, not this extension's identity |
| `agent-system/extensions/python/context/project/python/domain/theory-lib-patterns.md` | `import z3` | Same — ModelChecker Python code sample |
| `agent-system/extensions/python/context/project/python/patterns/semantic-evaluation.md` | "For symbolic evaluation (e.g., with Z3): ... `import z3` ... `z3.ExprRef`" | Same — ModelChecker Python code sample |
| `agent-system/extensions/python/index-entries.json` | `"z3"` as a keyword in an entry describing `model-checker-api.md`'s subject matter | Keyword describing the library topic, not this extension's identity |

## unrelated (2 files -- left untouched)

| Path | Occurrence quoted | Why unrelated |
|---|---|---|
| `agent-system/extensions/core/scripts/tests/test-git-commit-scoped.sh` | "# --- Z3: partial drop with a committable survivor -- exit 7 ...", `repo_z3=`, `before_z3=` | `Z3` is this suite's own sequential test-case label (alongside Z1/Z2/Z4), unrelated to the solver extension |
| `agent-system/extensions/lean/scripts/tests/test-lean-challenge-snapshot.sh` | "Z3 (closing a pre-existing coverage gap)", "Z4: Z1's exit 72 and Z3's exit 71", `make_repo("z3", ...)`, `z3_rc=` | Same pattern — `Z3` is this suite's own case label, not the solver extension |

A blind global substitution across the tree would have corrupted both files' test-case labels;
this is exactly the risk the plan's Risks & Mitigations table names and Phase 5/6 avoid by
editing file-by-file from this record.

## out-of-scope-identity (1 file -- deliberately excluded)

| Path | Occurrence quoted | Grounds for exclusion |
|---|---|---|
| `agent-system/extensions/core/context/patterns/bounded-build-waiter.md` | `` `z3/agents/z3-research-agent.md` `` row, part of a derived-surface-count table (identity row: "z3 2") | Named out of scope by the task description: the derived count there is contended by six other open records (439, 454, 542, 552, 561, 641). This task's rename would make the row's path stale; it is left for the record that owns the file, per the plan's Non-Goals. |

## `.opencode/extensions/z3/` -- excluded, no mirrored change

Measured: `agent-system/.opencode/extensions/z3/` is git-tracked (unlike the gitignored
`.claude/` deploy mirror) and holds 14 files. `diff -rq agent-system/extensions/z3/
.opencode/extensions/z3/` shows **8 of 14 files differ** (manifest.json, README.md,
index-entries.json, opencode-agents.json, both agent bodies, both skill bodies) — it is an
independently diverged copy, not a deploy mirror of the source store. Only a deprecated script
references `.opencode/extensions`, and no gate's `input_corpus` in `scripts/gate-registry.data`
covers `.opencode/`. It receives no mirrored change: reached by no live writer, covered by no
gate corpus, and the task description does not ask about it.

## Follow-ups recorded (not work for this task)

1. **`extensions/approvals/README.md`'s underlying claim is already inaccurate.** Its "minimal
   shape" characterization describes a routing-exempt, no-task-type extension, but the extension
   being renamed here has both `task_type` and a `routing_agents` block — true before this task
   and remains true after (the hybrid shape is unchanged by the rename). This task renames only
   the identifier inside the existing sentence; correcting the claim itself is a follow-up for a
   separate record.
2. **A named extension-rename procedure in `docs/guides/creating-extensions.md`.** The research
   report recommends documenting a general extension-rename checklist (source-store move, manifest
   rewiring, cross-reference census, lint-array re-pointing, migration-note phrasing, redeploy
   ordering) as reusable guidance. This task performs one instance of that procedure but does not
   write the generalised guide.

## Verdict totals

- `identity`: 25 (Phase 5) + 6 (Phase 6, the renamed fixture counted once) = 31, plus the
  extension's own 14 files (Phase 2) = 45 files/paths carrying a landed identity edit.
- `library`: 4
- `unrelated`: 2
- `out-of-scope-identity`: 1
- `.opencode/` tracked parallel copy: 1 directory (14 files), excluded with grounds, not counted
  in the 37/38 census (it sits inside `.opencode/`, not `agent-system/`).

37 (content census) + 1 (filename-only match) = 38 distinct census hits, all assigned:
25 + 6 + 4 + 2 + 1 = 38. Confirmed exhaustive.
