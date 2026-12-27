# Research Report: Task #926

**Task**: 926 - Add a manifest documentation block and a doc-layer registry library
**Started**: 2026-12-26T23:17:00Z
**Completed**: 2026-12-27T07:40:00Z
**Effort**: medium
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/scripts/lib/manifest-routing-lib.sh`,
  `agent-system/extensions/core/scripts/check-extension-docs.sh`,
  `agent-system/extensions/core/docs/guides/creating-extensions.md`,
  `agent-system/extensions/core/context/guides/extension-development.md`,
  `agent-system/extensions/core/docs/architecture/extension-system.md`,
  `agent-system/extensions/core/context/standards/documentation-standards.md`,
  `agent-system/extensions/core/context/standards/repo-level-declarations.md`,
  `agent-system/extensions/core/scripts/lib/coupled-surface-lib.sh`,
  `agent-system/extensions/core/scripts/validate-artifact.sh`,
  `agent-system/extensions/core/scripts/tests/test-dependency-liveness-lib.sh`,
  `.claude-extensions.json`, `.claude/extensions/*/manifest.json`,
  `agent-system/extensions/*/manifest.json`, `lua/neotex/plugins/ai/shared/extensions/manifest.lua`
- Direct environment probe: `.claude/extensions/` (14 loaded) vs `agent-system/extensions/`
  (25 in source store) directory listings
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- A `documentation` manifest block can be added with **zero loader changes**: the Lua loader
  (`manifest.lua`) validates only a small required-field allowlist and never rejects an unknown
  top-level key — `observers` and the top-level `hooks` block already prove this pattern works
  today with no `merge_targets` entry of their own.
- The correct resolution shape is the **`observers` block precedent exactly**, not the
  first-match-wins `routing_lookup`/`routing_lookup_flat` ladder: every loaded extension's
  `documentation` entries are fan-out/resolve-ALL, read live from
  `${ROUTE_MANIFEST_ROOT:-.claude}/extensions/*/manifest.json` (the **deployed, loaded-only**
  tree — confirmed live: 14 directories under `.claude/extensions/` vs. 25 under
  `agent-system/extensions/`). No new merge target is needed for the same reason `observers`
  needed none.
- `scripts/check-extension-docs.sh` already has a well-worn template for the new schema-
  validation rule in Rule W (`check_lifecycle_hooks_resolve`, top-level `hooks`) and Rule X
  (`check_observers_resolve` / `check_observers_documented`, the `observers` block) — the new
  rule should be modeled line-for-line on Rule X's structural half (allowed-keys check,
  required-key check, `fail()` vs. `advisory()` split for deploy-timing) plus new content:
  "standard" field must resolve to an existing context file, and "lint" field's command must be
  resolvable.
- `.claude-extensions.json`'s `coupled_generated_surfaces` entry (`scripts/lib/coupled-surface-lib.sh`
  + its `validate-artifact.sh` consumer) is the closest existing precedent for the "match a set
  of changed paths to the layers they make due" half of the new library: `trigger_glob` entries
  matched via bash's unquoted `[[ path == glob ]]` (where `*` crosses `/`), with a fail-open,
  drop-malformed-entry-with-one-warning posture.
- `check-extension-docs.sh`'s "every declared X must be documented in README.md" sub-check
  (Rule X's `check_observers_documented`) is a second mechanical precedent worth reusing for the
  new block, but the task's own CORE'S OWN LAYERS language is more demanding than that precedent:
  it requires FOUR separate authoring documents (not just one README mention) to state the new
  block, a materially wider documentation footprint than `observers` or `hooks` ever required.
- The environment's `verify-deploy.sh` DONE WHEN baseline could not be completed in this research
  pass — see Risks & Mitigations.

## Context & Scope

Task 926 adds a `documentation` block to `manifest.json` (modeled on the existing `observers`
block) so an extension can declare which documentation layers (paths/globs, standard, optional
lint/check command plus tier, and a reconciliation trigger) it is responsible for, plus one
library (`scripts/lib/doc-layers-lib.sh`) that resolves every loaded extension's declared layers
into a registry, lists them, and matches a set of changed paths against the layers they make due.
`scripts/check-extension-docs.sh` gains schema validation of the new block. Core's manifest
declares the layers it already informally maintains (the README/EXTENSION.md pair,
`docs/**`, the context tree + `index-entries.json`, the generated CLAUDE.md sections, and
`specs/**` as the layer the two no-citation rules exempt). Four authoring documents must state
the new block. In-source comments/script headers/docstrings are explicitly out of scope as
layers. This research scoped itself to: (1) the exact precedent shape to follow for the manifest
field and its resolver, (2) where `check-extension-docs.sh`'s new rule should slot in and what it
should check, (3) which of the four named authoring documents needs which content, and (4) what
the DONE WHEN clause's baseline-measurement step actually requires operationally.

Out of scope for this research round (left for planning/implementation): the exact field names
beyond the four the task description already fixes (id; paths/globs + repo-relative-vs-source-
store flag; standard; optional lint/check command + tier; trigger), the precise test-suite file
list, and the literal diff text for each of the four authoring documents.

## Findings

### Codebase Patterns

**1. The `observers` block is the load-bearing precedent, not `hooks`.** Both exist today
(`manifest-routing-lib.sh`'s header, lines 1-70) but they are structurally different:
- Top-level `hooks` (lifecycle hooks: `preflight`/`context_injection`/`verification`/
  `postflight`) requires a matching single-valued `task_type` on the manifest and resolves by
  STRING EQUALITY (`skill_get_extension_dir()` in `skill-base.sh`) — a per-domain, not
  cross-cutting, seam. `creating-extensions.md`'s own "Lifecycle Hooks" section states plainly:
  "There is, correspondingly, no extension-declarable seam for cross-cutting,
  task-type-independent pre-dispatch injection" without a core code change.
- `observers` resolves by **resolve-ALL fan-out** across every loaded extension's manifest
  (core included — "there is no precedence to establish when every match fires"), matched on
  `topic`/`task_type` with prefix-awareness. This is the shape the task description explicitly
  cites as precedent ("The declaration follows the precedent of the `observers` block ... so the
  extension loader needs no new merge target").

A documentation-layer registry is unambiguously resolve-ALL (every loaded extension's declared
layers all belong in the registry simultaneously; there is no "first extension wins" concept),
so the new library should mirror `routing_resolve_observers()`
(`agent-system/extensions/core/scripts/lib/manifest-routing-lib.sh:287-333`) almost exactly:
iterate `"${ROUTE_MANIFEST_ROOT:-.claude}"/extensions/*/manifest.json` in glob order, `jq -r
'has("documentation")'` per manifest, then per-key field reads, emitting one TAB-separated line
per layer on stdout via plain command substitution (never the `_ROUTE_LAST_VALUE` globals the
two first-match-wins ladders use — that global-based contract is explicitly reserved for
`routing_lookup`/`routing_lookup_flat` by the same file's own header comment).

**2. The deployed-tree-only, loaded-only read is already proven, not hypothetical.** Verified
directly in this environment:
```
.claude/extensions/        (14 dirs: approvals core email git lean literature logos nix nvim
                             sapience solver translation typescript typst)
agent-system/extensions/   (25 dirs/files: approvals books core cslib email epidemiology
                             filetypes formal founder git latex lean literature logos nix nvim
                             present python README.md rust sapience slidev solver translation
                             typescript typst web)
```
`manifest-routing-lib.sh`'s own header states the rule generally: "Manifest source:
`${ROUTE_MANIFEST_ROOT:-.claude}/extensions/*/manifest.json`... resolving against the DEPLOYED
tree... not the `agent-system/extensions/**` source store," with a `ROUTE_MANIFEST_ROOT`
override for validation-only callers (lint/test scripts) to point at the source store instead.
This single mechanism already satisfies the task's DONE WHEN clause "a consumer repository's
registry lists them only while that extension is loaded" with no new code: reading
`.claude/extensions/*/manifest.json` (not `agent-system/extensions/*/manifest.json`) is
sufficient by construction, because `install-extension.sh`'s loader only populates
`.claude/extensions/<name>/` for a loaded extension.

**3. `check-extension-docs.sh` has two directly-reusable rule templates (W and X).** Full text
read at `agent-system/extensions/core/scripts/check-extension-docs.sh:626-760`. Rule W
(`check_lifecycle_hooks_resolve`) validates stage-name enum membership, basename resolution
against `provides.scripts`, and deploy-timing (`advisory()` if not yet deployed/not executable,
never `fail()` for that sub-case — "a source-store edit legitimately precedes a deploy"). Rule X
(`check_observers_resolve` + `check_observers_documented`) is "Modeled line-for-line on
`check_lifecycle_hooks_resolve` (Rule W) for the structural half, including its
ADVISORY-vs-`fail()` split," plus an allowed-keys stray-key check and a required-key check
(`script`; at least one of `topic`/`task_type`). `check_observers_documented` requires each
declared observer key or its script's basename to appear in the declaring extension's own
`README.md`, modeled on `check_readme_vs_manifest`'s commands sub-check.

The new Rule (call it **Rule Y** — the next unused letter after X in the script's own
letter-indexed header comment at lines 52-82) should structurally clone Rule X's `fail()`/
`advisory()` split for its own two deploy-dependent sub-checks (a `lint` command naming a script
that isn't yet deployed should be `advisory()`, not `fail()`), and add genuinely new checks the
task description calls for: (a) unknown field in a layer entry -> `fail()`; (b) `standard` naming
a context-file path that does not exist on disk -> `fail()`; (c) `lint`/check command naming a
script basename not declared in `provides.scripts` -> `fail()` (same non-deployable-regardless-
of-redeploy reasoning as Rule W/X); (d) the lint/check command's declared tier not one of
`blocking`/`advisory` -> `fail()`.

**4. `coupled_generated_surfaces` is the closest existing precedent for path-matching, not a
routing resolver.** Full schema read at `repo-level-declarations.md:159-194`:
```json
{"coupled_generated_surfaces": [{"trigger_glob": "...", "generated_paths": ["..."],
  "commit_blocking": true, "note": "..."}]}
```
with matching semantics explicitly "bash glob matching, not POSIX pathname expansion" — `*`
crosses `/`. `scripts/lib/coupled-surface-lib.sh` is the promoted reader (`_cgs_find_repo_root`,
`_cgs_resolve_repo_root`, `_cgs_load_entries_json`, `_cgs_entries` — fail-open, drop-malformed-
entry-with-one-warning, never a crash); `scripts/validate-artifact.sh:780-830` is the consumer
that does the actual glob match: `for path in "${_ftm_paths[@]}"; do if [[ "$path" ==
$_cgs_trigger ]]; then ...`, deliberately UNQUOTED on the right-hand side (ShellCheck SC2053
suppressed inline) because quoting would turn the declared glob into a literal string.

This is the right template for `doc-layers-lib.sh`'s "match a set of changed paths to the layers
they make due" function: iterate declared layers' `paths`/globs the same unquoted way, treating
each layer's `trigger` the same way `coupled_generated_surfaces` treats `trigger_glob`. Note one
scope question this raises for planning: `coupled_generated_surfaces` is a `.claude-extensions.json`
sibling-key (repo-level, hand-authored by the consumer repository), structurally different from
a manifest-declared, per-extension block. The doc-layers registry is manifest-declared (per the
task description), so its matching function lives in `doc-layers-lib.sh` directly rather than
being a second `.claude-extensions.json` reader — but the glob-matching *idiom* (unquoted `[[
path == glob ]]`) should be copied byte-for-byte for consistency with the one existing
glob-matching consumer in this codebase.

**5. The Lua loader needs zero changes — confirmed by direct inspection.** `manifest.lua`'s
`M.validate()` (`lua/neotex/plugins/ai/shared/extensions/manifest.lua:119-145`) calls only
`validate_required_fields` (checks a small required list: `name`, `version`, `description`,
`provides`, `merge_targets`) and `validate_provides`/`validate_merge_targets`. No function
rejects, allowlists, or even inspects an unrecognized top-level key. `observers` and the
top-level `hooks` object already exist in multiple manifests today with zero special-casing in
this file — direct proof the same will hold for a new `documentation` top-level key.

**6. `.claude-extensions.json`'s `extensions` map independently confirms loaded-vs-available.**
Read directly: top-level keys are extension names with `"status": "active"` for each currently
loaded extension (`logos`, etc. observed with full `installed_files`/`merged_sections`
metadata). This is a second, independent signal of load state beyond the
`.claude/extensions/*/` directory-existence test `manifest-routing-lib.sh` already uses — the
new library should use the SAME signal the existing resolver uses (directory/manifest
existence under `.claude/extensions/`), not re-derive load state from `.claude-extensions.json`,
to avoid introducing a second, possibly-divergent source of truth for "is this extension
loaded."

**7. Core's own base layer set, as named in the task description, maps cleanly onto concrete
mechanisms already in this codebase**, which the planner can cite directly when drafting core's
own `documentation` block entries:
- The per-extension README.md/EXTENSION.md pair -> linted today by `check-extension-docs.sh`
  itself (`check_file`, `check_readme_vs_manifest`, Rule U's `check_extension_md_length`).
- `docs/**` -> no existing automated lint found in this pass beyond dangling-link checks (Rule
  G, `check_dangling_contract_references`, project-wide not per-layer).
- The context tree + `index-entries.json` -> Rules R/S/T (`check_line_count_accuracy`,
  `check_deployed_index_orphans`, `check_index_entries_schema`), governed by
  `context/index.schema.json`.
- The generated CLAUDE.md sections -> `merge_targets.claudemd`/`generate_claudemd()`, governed
  by `extension-slim-standard.md` (Rules U/V).
- `specs/**` artifacts as the layer the two no-citation rules exempt -> confirmed: both
  `rules/no-task-references-in-deliverables.md` and `rules/no-record-versioning-in-deliverables.md`
  (read in full this session) state the identical exemption list — `specs/**/*` (plus git commit
  messages and PR/branch metadata) — making `specs/**` the one layer whose "standard" is defined
  by what it is EXEMPT from rather than what it must conform to. This is a genuinely different
  shape from every other layer (every other layer's `standard` field names a document the layer
  must COMPLY with; this one names documents the layer is EXCLUDED from). The field schema should
  accommodate this without a special case if `standard` is read as "the governing document," and
  core's own `specs/**` entry simply names one of the two exemption rules (or a new pointer doc)
  as that governing document — worth an explicit decision at plan time rather than silently
  warping the field semantics for one entry.

**8. `extension-slim-standard.md` is cited in the task description as a source for settling the
field set, but it does not itself contain a layer/trigger schema** — it is a *consumer* of the
same underlying concept (EXTENSION.md as a documentation surface with a size ceiling,
`claudemd-size-budget.json` as an external-config precedent for "a ceiling declared outside
manifest.json when a manifest-schema change is already in flight elsewhere" — not directly
applicable here since this task IS the manifest-schema change). Its main contribution to this
task is the EXTENSION.md/README.md-vs-context-file content-placement table (`Sections That Must
Move to Context Files`), useful context for deciding what counts as a "standard" governing a
layer, not a structural precedent for the block itself.

**9. Authoring-document footprint is wider than any single existing precedent.** Neither
`observers` nor top-level `hooks` is documented in `extension-development.md`'s "Manifest
Fields" table or in `extension-system.md`'s "Manifest (manifest.json)" `### 1. Manifest` schema
section/field table — both fields are documented ONLY in `creating-extensions.md` (the
guide-with-worked-examples file). The task explicitly names all FOUR files
(`docs/guides/creating-extensions.md`, `context/guides/extension-development.md`,
`docs/architecture/extension-system.md`, `context/standards/documentation-standards.md`) as
needing to state the block — a stronger documentation obligation than the system has ever
applied to a manifest-schema addition before. Concretely, at minimum:
- `creating-extensions.md` needs the full worked section (schema, example, adding-to-your-
  extension walkthrough) — mirrors the existing `### Observer Schema` / `### Example` / `###
  Adding an Observer to Your Extension` subsections (lines 961-1106).
- `extension-development.md`'s "Manifest Fields" table (lines 76-97) needs one new row for
  `documentation` (optional, resolve-ALL like `observers`), with a one-line description and a
  pointer to `creating-extensions.md` for full schema — the table currently omits `observers`/
  `hooks` entirely, so this task would be the first to add a block-level field row there at all.
- `extension-system.md`'s `### 1. Manifest` JSON example (lines 168-213) and field table (lines
  217-225) need the same addition — this file's example manifest also currently omits
  `observers`/top-level `hooks` from its illustrative JSON, so adding `documentation` here
  (and arguably `observers`/`hooks` too, though that is explicitly out of this task's scope) is
  new ground.
- `documentation-standards.md` is the one file whose fit is least mechanical: it is a prose
  style/formatting standard (naming conventions, line length, prohibited content, README
  requirements), not a manifest-schema reference. Its natural slot is the existing `## Directory
  Purpose` section (docs/ vs. context/ distinction, lines 265-295) or a new subsection near it,
  stating that an extension's `documentation` manifest block is how it declares ownership of
  documentation outside the two directories this standard otherwise governs by convention (and
  pointing at `creating-extensions.md` for the schema, rather than restating it — consistent
  with this repo's "one place states a contract, everywhere else points at it" convention seen
  throughout `check-extension-docs.sh`'s own rule comments).

### External Resources

No external (non-codebase) research was needed: this is a self-contained, in-repo manifest-
schema and shell-library design question with every relevant precedent already in the source
store.

### Generated/Derived Companion Surfaces

None identified. The `documentation` manifest block and `doc-layers-lib.sh` are new, hand-
authored additions; the only "regenerated" surface in scope is the deployed `.claude/` mirror
itself (`manifest.json`, `scripts/lib/doc-layers-lib.sh`, `scripts/check-extension-docs.sh`),
which is produced by the existing deploy pipeline from the source-store edits this task makes —
not a second, independently-generated derived artifact requiring its own reconciliation step.
`index-entries.json` is NOT touched by this task's own `provides.context` category (no new
context files are added by this task's SURFACES list), so no index-entry regeneration is owed
either.

## Recommendations

1. **Manifest field shape** — model `documentation` as a resolve-ALL object (like `observers`,
   not a first-match-wins routing table), e.g.:
   ```json
   "documentation": {
     "<layer-id>": {
       "paths": ["glob-or-literal", "..."],
       "relative_to": "repo" | "source_store",
       "standard": "context/path/to/standard.md",
       "lint": "scripts/your-check.sh",
       "lint_tier": "blocking" | "advisory",
       "trigger": "glob-or-literal-changed-path-pattern"
     }
   }
   ```
   `lint`/`lint_tier` should be an optional pair (both present or both absent — reject one
   without the other in the new check-extension-docs.sh rule, mirroring how `observers` requires
   at least one of `topic`/`task_type` together). `paths` doubling as `trigger` by default (when
   `trigger` is omitted) is a reasonable default to settle at plan time, keeping the minimum
   required fields down to `paths`, `relative_to`, and `standard`.
2. **Resolver** — write `doc_layers_resolve()` in `scripts/lib/doc-layers-lib.sh` as a structural
   clone of `routing_resolve_observers()`: same `${ROUTE_MANIFEST_ROOT:-.claude}` root variable
   (so the exact same `ROUTE_MANIFEST_ROOT=agent-system` override lets validation-only callers
   check the source store), same TAB-separated-line-per-entry stdout contract, same "never
   `exit`, always return 0, every var `local`/unset before return" discipline stated in that
   file's own header contract (lines 28-38). Add a sibling `doc_layers_match()` function that
   takes a changed-path list and emits the subset of resolved layers whose `trigger` matches,
   using the exact unquoted `[[ "$path" == $trigger ]]` idiom `validate-artifact.sh`'s
   `coupled_generated_surfaces` consumer already uses (lines 798-808), including the same
   ShellCheck SC2053 suppression comment explaining why it is deliberately unquoted.
3. **check-extension-docs.sh new rule (Rule Y)** — clone Rule X's two-function shape
   (`check_documentation_resolve` + a documentation-requirement sub-check), reusing its
   `fail()`/`advisory()` split verbatim for deploy-timing of the `lint` script, and add the
   schema checks the task description calls for: unknown field, `standard` not resolving to an
   existing file, `lint` command whose basename is not in `provides.scripts` (same
   never-deploys-regardless-of-redeploy reasoning Rules W/X already use), and `lint_tier` outside
   its two-value enum.
4. **Core's own manifest entries** — add five `documentation` entries to
   `agent-system/extensions/core/manifest.json` for the base layers named in the task
   description (README/EXTENSION.md pair, `docs/**`, context tree + index-entries.json,
   generated CLAUDE.md sections, `specs/**`). Settle at plan time whether the `specs/**` entry's
   `standard` field should point at one or both of the two no-citation rules, or at a new small
   pointer document that names both — Finding 7 above flags this as the one layer whose shape
   (standard-as-exemption rather than standard-as-compliance-target) is structurally different
   from every other entry.
5. **Authoring documents** — write the full worked section in `creating-extensions.md` (schema +
   example + walkthrough, modeled on the existing Observer Schema section), add a single new
   table row (plus brief prose) to `extension-development.md`'s Manifest Fields table and
   `extension-system.md`'s manifest field table/example, and add a short pointer subsection to
   `documentation-standards.md`'s Directory Purpose area that states the block's existence and
   points at `creating-extensions.md` for the schema rather than duplicating it.
6. **Test suite** — model `scripts/tests/test-doc-layers-lib.sh` on
   `test-dependency-liveness-lib.sh`'s structural pattern (direct-source-and-call,
   `common_test_resolve_subject` for source-store-only resolution, `mktemp -d` fixture root with
   an `EXIT` trap). Per the task's DONE WHEN clause, cover resolution across loaded vs. unloaded
   extensions (construct a fixture `extensions/` tree with some manifest directories present and
   some absent, assert the registry only lists the present ones) and changed-path matching
   (assert `doc_layers_match()` returns the right subset for a representative path list,
   including a path matching no layer and a path matching more than one layer if the task's own
   layer set permits overlap). If the fixture needs `agent-system/extensions/core/scripts/lib/`
   itself as a resolution target, add the new test's basename to `run-all.sh`'s
   `SOURCE_STORE_REQUIRED_BASENAMES` array (already the case for `test-dependency-liveness-lib.sh`
   itself) rather than assuming the deployed tree is always present for test fixtures.
7. **`provides.scripts` registration** — add `lib/doc-layers-lib.sh` to core's own
   `manifest.json`'s `provides.scripts` array (core already lists ~100+ `lib/*.sh` entries there
   in alphabetical order; insert at the correct alphabetical position) so the new library
   deploys through the ordinary flat-deploy mechanism `Hook Schema`/`Observer Schema` both
   depend on by basename resolution.

## Decisions

- **Resolver shape is resolve-ALL (the `observers` precedent), not first-match-wins (the
  `routing_lookup`/`routing_lookup_flat` precedent).** A documentation layer is additive by
  construction (an extension only ever ADDS layers, per the task description itself), so there
  is no precedence question to settle the way routing agent assignment has one. This mirrors
  `manifest-routing-lib.sh`'s own explicit design note that observers are "a different shape on
  purpose" from the two first-match-wins ladders, and the same reasoning transfers directly.
- **Manifest source for the registry is the deployed, loaded-only tree
  (`${ROUTE_MANIFEST_ROOT:-.claude}/extensions/*/manifest.json`), never the source store, except
  for a validation-only caller that explicitly overrides the root the same way
  `lint-routing-wiring.sh`/`test-routing-resolution.sh` already do.** This is the mechanism that
  satisfies "a consumer repository's registry lists them only while that extension is loaded"
  with zero new merge-target work, confirmed live against this environment's own 14-loaded-vs-
  25-available extension counts.
- **No change to `manifest.lua` or any other Lua loader file is in scope.** Direct inspection of
  `M.validate()`'s required-field and provides/merge_targets checks confirms an unknown top-level
  key is never rejected; `observers` and top-level `hooks` are the living proof this already
  works unmodified for two prior block-shaped additions.
- **`extension-slim-standard.md` is read-as-context, not modified.** It is named in the task
  description as a reference the *field-set* decision should be "settled against," not one of
  the four authoring documents the new block's existence must be *stated in* — those are the
  separately and explicitly named four files.

## Risks & Mitigations

- **Risk**: `bash .claude/scripts/verify-deploy.sh` did not complete within a 180-second
  foreground timeout in this research session, which was running alongside roughly 80 other
  concurrent sibling dispatches sharing this same working tree (per the dispatch's own
  Territory/concurrency-note context). The task's DONE WHEN clause requires this script's
  pre-change baseline to be "measured and recorded before any edit." **Mitigation**: this is
  recorded as an `issue-record.sh` entry (class `environment`, severity `minor`) for this
  dispatch. The implementation phase should run `verify-deploy.sh` with a longer timeout
  (300s or more) and route its full output to a file rather than through a buffering `tail`
  pipe, ideally at a point in the orchestration cycle with less concurrent contention, and record
  the captured pass/fail/advisory-count baseline in its own plan or summary artifact before
  making the first edit.
- **Risk**: the `specs/**` layer's `standard` field has no single governing document to point
  at — it is defined by what it is EXEMPT from (two separate no-citation rules), not what it must
  comply with, unlike every other layer in core's base set. Silently picking one of the two rules
  arbitrarily would under-represent the exemption; inventing a field distinction just for this
  one entry risks overfitting the schema to a single case. **Mitigation**: flagged explicitly in
  Findings #7 and Recommendations #4 for a plan-time decision — either both rules named (if the
  schema's `standard` field is widened to accept a list) or a small new pointer document that
  states the exemption and links both.
- **Risk**: the four-authoring-document requirement is broader than any prior manifest-block
  addition in this codebase (`observers`/top-level `hooks` each landed in `creating-extensions.md`
  alone). A plan that treats this as "update one file" by analogy to those two precedents would
  under-deliver against the task's explicit DONE WHEN clause ("the authoring documents state the
  block," plural, four named files). **Mitigation**: Findings #9 and Recommendations #5 give a
  concrete, minimal per-file content plan for each of the four, sized to each file's own existing
  role (full worked section only in `creating-extensions.md`; a one-row table addition in the
  two schema-reference files; a short pointer subsection in the style-standard file) rather than
  duplicating the full schema four times.

## Context Extension Recommendations

- **Topic**: Manifest schema reference consolidation.
- **Gap**: `extension-development.md`'s "Manifest Fields" table and `extension-system.md`'s
  manifest field table both currently omit `observers` and top-level `hooks` entirely — neither
  file is a complete schema reference today, which this task's four-document requirement
  partially (but only partially, for the one new field) remedies.
- **Recommendation**: a follow-up task (out of scope here) could backfill `observers` and
  `hooks` rows into both tables for completeness, once this task's `documentation` row lands as
  a working example of the pattern.

## Appendix

### Search Queries / Commands Used

- `grep -rl '"observers"' / '"hooks"' agent-system/extensions/*/manifest.json`
- `python3 -c "import json; ..."` against several extension `manifest.json` files to inspect
  `observers`/`hooks` shapes directly
- `cat/sed -n` reads of `manifest-routing-lib.sh`, `check-extension-docs.sh` (Rules W/X and the
  letter index), `creating-extensions.md` (Lifecycle Hooks + Post-Task Observers sections in
  full), `extension-development.md` (Manifest Fields), `extension-system.md` (Manifest schema
  section), `documentation-standards.md` (headings), `repo-level-declarations.md`
  (`coupled_generated_surfaces` schema), `coupled-surface-lib.sh`, `validate-artifact.sh`'s glob-
  match consumer, `test-dependency-liveness-lib.sh` (test-suite structural model),
  `extension-slim-standard.md` (full read)
- `ls .claude/extensions/` vs. `ls agent-system/extensions/` (live loaded-vs-available count)
- `python3 -c "import json; ..." .claude-extensions.json` (load-state confirmation)
- `grep -n "validate\|required" lua/neotex/plugins/ai/shared/extensions/manifest.lua`
- `timeout 180 bash .claude/scripts/verify-deploy.sh` (did not complete; see Risks)

### References

- `agent-system/extensions/core/scripts/lib/manifest-routing-lib.sh` (lines 1-75, 260-333)
- `agent-system/extensions/core/scripts/check-extension-docs.sh` (lines 1-90, 626-760, 1640-1690)
- `agent-system/extensions/core/docs/guides/creating-extensions.md` (lines 700-1108)
- `agent-system/extensions/core/context/guides/extension-development.md` (lines 76-148)
- `agent-system/extensions/core/docs/architecture/extension-system.md` (lines 164-234)
- `agent-system/extensions/core/context/standards/documentation-standards.md` (headings, lines
  95-135, 265-295)
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` (lines 1-55,
  159-194)
- `agent-system/extensions/core/scripts/lib/coupled-surface-lib.sh` (lines 1-120)
- `agent-system/extensions/core/scripts/validate-artifact.sh` (lines 780-830)
- `agent-system/extensions/core/scripts/tests/test-dependency-liveness-lib.sh` (lines 1-50)
- `agent-system/extensions/core/docs/reference/standards/extension-slim-standard.md` (full file)
- `.claude/rules/no-task-references-in-deliverables.md`,
  `.claude/rules/no-record-versioning-in-deliverables.md` (full text, from session context)
- `lua/neotex/plugins/ai/shared/extensions/manifest.lua` (lines 39-145)
