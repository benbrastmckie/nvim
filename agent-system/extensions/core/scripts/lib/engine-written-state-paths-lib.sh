#!/usr/bin/env bash
# engine-written-state-paths-lib.sh - Single home of the engine-written-state path set that
# every file_scope Containment site must admit regardless of the declared task's own
# file_scope. Modelled structurally on scripts/lib/derived-artifact-probe-lib.sh's header style:
# a contract statement, the fail-open posture, and an explicit enumeration of its consumers.
# Sourced, never executed; sets no shell options a caller inherits; exports nothing a caller
# must guess at.
#
# Contract: the Containment predicate -- one concrete path tested against one task's own
# declared file_scope -- is checked at three independent sites. Each site must additionally
# admit a small, fixed set of paths the AGENT SYSTEM ITSELF writes on behalf of every (or many)
# tasks, never on behalf of one task's declared territory, so those paths are never dropped as
# a false "scope excursion". This file is the ONE place that set is defined; a site widens its
# own scope by sourcing this file and calling engine_written_state_paths, never by hand-copying
# the literal list again.
#
# Admission bar (apply verbatim before adding a new member): a candidate must be BOTH (a)
# engine-written on behalf of every/many tasks, not authored by one task's own agent dispatch,
# AND (b) never legitimately declarable in any one task's own file_scope. A path that fails
# either half does not belong here -- widening this list weakens every Containment site's
# excursion guard at once.
#
# Criterion (b) covers two distinct senses of "declarable", and only one of them disqualifies a
# candidate:
#   (i)  a task's own deliberate, authored edit to one specific entry -- this is properly
#        declared in that task's own file_scope today, and allowlist admission does not change
#        that: admission here is additive to a task's own declaration, never exclusive with it.
#        A task that legitimately declares a path in its own file_scope is unaffected by that
#        same path also being a member of this list.
#   (ii) the mechanical, repo-wide line_count correction that generate-context-line-counts.sh
#        --write performs on every entry of every extension's index-entries.json on every
#        redeploy, regardless of which extension the committing task touched -- this is the sense
#        the bar means to exclude, because no single task's declaration could describe the set in
#        advance: it depends on which *other* extensions' context docs have drifted since the
#        last redeploy, not on anything the committing task did. A candidate whose only
#        disqualifying "declarability" is sense (ii) still satisfies criterion (b) and may be
#        admitted; this carve-out is keyed narrowly to that mechanical-regeneration condition and
#        does not reach the rejected candidates below.
#
# specs/ROADMAP.md satisfies both halves of the bar for the same reason specs/TODO.md does. It is
# generated in full by roadmap-integration.sh from specs/state.json, and state-write.sh renders
# it on every --regen-todo write -- the one chokepoint every status-changing path funnels
# through -- so a dispatch that changes any task's status rewrites it on behalf of whatever the
# store now holds, not on behalf of that dispatch's own declared territory. Which lines move
# depends on which OTHER tasks' statuses and milestones have changed, so no single task's
# file_scope could describe the set in advance: criterion (b)'s sense (ii) carve-out applies
# exactly as it does to the mechanical line_count correction. A task that also declares the path
# deliberately -- regenerating it as its own deliverable -- is unaffected, per sense (i).
#
# Rejected candidates and why each fails the bar:
#   - specs/CHANGE_LOG.md   - no live path writes it; fails the "every/many tasks" half outright,
#                             not merely a narrower writer population.
#   - specs/README.md       - static; not written by the engine on behalf of any task.
#   - any task-owned specs/{NNN}_*/ path - this is exactly the territory file_scope already
#                             exists to describe; a task's own directory belongs in that task's
#                             own declared file_scope, not in a universal allowlist that bypasses
#                             the declaration mechanism entirely. The carve-out above does not
#                             reach this rejection: a task-owned path's declarability is always
#                             sense (i), never sense (ii).
#   - agent-system/extensions/*/manifest.json - deliberately excluded from this list. A different,
#                             already-landed mechanism admits it instead: a local, per-site,
#                             structurally-derived splice keyed on a files_touched path under that
#                             same extension's scripts/** tree. Adding it here as well would
#                             create two live, independently-editable rules governing one path;
#                             do not re-add it a second time.
#
# Staleness note: this list is a fixed literal, not derived from a filesystem scan, so it goes
# stale exactly once per extension lifecycle event. A newly created extension owes a new literal
# here (see docs/guides/creating-extensions.md's index-entries.json section) -- until it is
# added, that one extension's index-entries.json reproduces today's pre-widening drop, and no
# other extension is affected. A stale member left behind for a removed extension is harmless: it
# never matches a real path again.
#
# Fail-open posture, mirrored at every consumer (not inside this file): a failed `source` of
# this file, or a call to engine_written_state_paths that yields an empty/unparseable result,
# must never narrow a site's admitted scope below what it admits today. Every consumer falls
# back to the hardcoded two-literal pair ("specs/TODO.md" "specs/state.json") in that case, so a
# library-resolution failure reproduces today's behavior exactly rather than silently emptying
# the splice. This file does not implement the fallback itself -- each consumer site does, right
# at its own call site, because a sourcing failure means code in THIS file cannot run at all.
#
# One exported function:
#
#   engine_written_state_paths - prints the compact JSON array of the three original
#     engine-written-state paths ("specs/TODO.md", "specs/state.json", "specs/events.jsonl")
#     plus one "agent-system/extensions/<ext>/index-entries.json" member per extension directory
#     (the mechanical line_count regeneration target described above) on stdout, rc 0. Built
#     with `printf` from a literal, NOT via `jq` -- this set is a fixed constant of the core
#     engine (no .claude-extensions.json lookup, unlike the derived-output probes in
#     derived-artifact-probe-lib.sh), so the function must not acquire a `jq` dependency it does
#     not need and must still succeed on a host without `jq` installed.
#
# Consumers (each MUST source this file and call engine_written_state_paths, never
# re-hand-copy the literal list):
#   - scripts/git-commit-scoped.sh (V10's containment_scope_arr splice)
#   - scripts/orchestrate-cycle-postflight.sh (WORK (h)'s effective_file_scope_json splice)
#   - scripts/git-commit-phase.sh (the Phase-Commit Containment Self-Check's file_scope_arr
#     splice)

# engine_written_state_paths
# Prints the compact JSON array of the three engine-written-state paths on stdout. Built from a
# literal via printf, not jq, so this function has no external-tool dependency and always
# succeeds. Always returns 0.
engine_written_state_paths() {
  printf '%s' '["specs/TODO.md","specs/ROADMAP.md","specs/state.json","specs/events.jsonl",'\
'"agent-system/extensions/approvals/index-entries.json",'\
'"agent-system/extensions/books/index-entries.json",'\
'"agent-system/extensions/core/index-entries.json",'\
'"agent-system/extensions/cslib/index-entries.json",'\
'"agent-system/extensions/email/index-entries.json",'\
'"agent-system/extensions/epidemiology/index-entries.json",'\
'"agent-system/extensions/filetypes/index-entries.json",'\
'"agent-system/extensions/formal/index-entries.json",'\
'"agent-system/extensions/founder/index-entries.json",'\
'"agent-system/extensions/git/index-entries.json",'\
'"agent-system/extensions/latex/index-entries.json",'\
'"agent-system/extensions/lean/index-entries.json",'\
'"agent-system/extensions/literature/index-entries.json",'\
'"agent-system/extensions/logos/index-entries.json",'\
'"agent-system/extensions/nix/index-entries.json",'\
'"agent-system/extensions/nvim/index-entries.json",'\
'"agent-system/extensions/present/index-entries.json",'\
'"agent-system/extensions/python/index-entries.json",'\
'"agent-system/extensions/rust/index-entries.json",'\
'"agent-system/extensions/sapience/index-entries.json",'\
'"agent-system/extensions/slidev/index-entries.json",'\
'"agent-system/extensions/solver/index-entries.json",'\
'"agent-system/extensions/translation/index-entries.json",'\
'"agent-system/extensions/typescript/index-entries.json",'\
'"agent-system/extensions/typst/index-entries.json",'\
'"agent-system/extensions/web/index-entries.json"]'
  return 0
}
