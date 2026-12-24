# Shared Registration Files: Categories, Not Paths

Every module task in a port edits a small, recurring set of files outside the module's own
directory -- not because each module task chooses to, but because landing a module correctly
requires registering it somewhere shared. A plan that does not name these explicitly
underestimates the task's real footprint and under-declares its `file_scope`.

## The Categories

Resolve each category against the *target* repository's own layout; do not carry a specific path
from this file or from any other port's experience.

| Category | What it is | Why every module task touches it |
|---|---|---|
| **Composition site** | The file assembling the full set of operations/modules into the running whole (see `shell-native-seam.md`'s composition call). | Every new native module must be added to the composition, and every shell-side removal edits the same call. |
| **Barrel export** | The module tree's aggregating export file. | A new module's public surface must be re-exported for anything outside the module to import it. |
| **Budget registry** | The file recording each module's or operation's performance budget. | A ported module adds its own budget row; the benchmark that exercises it reads from this registry. |
| **Benchmark-registration module** | The file wiring a new benchmark into the suite that runs them. | The module's own benchmark (stage 9 of the pipeline) must be discoverable by the runner. |
| **Package and diagnostics READMEs** | The module's own package-level index and any project-wide diagnostics index. | The module gate and a human reader both expect the carried/dropped case list and the module's description to be discoverable from these. |
| **Any tracked file the gate itself writes** | Output files a verification gate writes back into the tree as a side effect of running (a result file, a history log). | These are dirtied by *running the gate*, not by authoring work -- every task's closing phase writes them whether or not the task intended to, and a plan that does not expect this will be surprised by an unplanned diff. |

The last category is the one most easily missed: a plan that reasons only about files it intends
to author will omit a file the verification step itself rewrites as a byproduct, and then be
confused when that file appears modified in a commit the task never meant to touch.

## Why This Matters for Admission

Batch admission in this agent system is phase-blind and has no built-in mechanism for detecting
that several module tasks will all edit the same shared file -- a sequence of module tasks that
each touch the composition site, the barrel export, and the budget registry must be ordered by an
explicit dependency edge between them, not left for admission to notice and serialize on its own.
A port-planning phase that derives `file_scope` from the module's own row in the layering map
plus this category list, and declares the edges explicitly, avoids both an under-declared scope
and a silent collision with a sibling module task.
