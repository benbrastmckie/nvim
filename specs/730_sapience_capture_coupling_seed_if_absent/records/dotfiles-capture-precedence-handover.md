# Owner Handover: `~/.dotfiles/docs/sapience.md` Capture-Precedence Correction

## Target

`~/.dotfiles/docs/sapience.md`, "Adding a repository" section.

## The falsified sentence

Confirmed present at line 250 at this task's starting commit (`3810cb078`), and still present at
the time this record was written:

> Turning capture off for a repository whose extension stays loaded therefore does not hold —
> unload the extension instead.

## Why it is falsified

`scripts/setup-sapience-mcp.sh`'s `process_capture_set()` (the `--capture-set on` action body,
invoked by the `SessionStart` registration hook) used to re-assert `enabled` for any exact-path
`capture.projects[]` entry that was not already `enabled`, overwriting a deliberately `disabled`
entry at every session start in a repository whose extension stays loaded. This task's change
makes the `on` branch seed-if-absent: it now skips whenever the exact-path entry exists at all
(`enabled` or `disabled`), seeding a fresh entry only when none exists. An existing `disabled`
entry therefore survives every later session start, whether or not the extension stays loaded.

## The replacement statement the owner should make there

Turning capture off for a repository whose extension stays loaded now holds, because
session-start re-assertion seeds a fresh entry only when none exists yet — a `disabled` entry is
left untouched. Unloading the extension remains a separate, independently sufficient way to
assert `off` (unload is unconditional, and still re-asserts `off` on its own branch); it is just
no longer the only way to make `off` stick for a repository that stays loaded.

## Why this was not edited directly

`~/.dotfiles/docs/sapience.md` lives in a different repository than this task. Per
`.claude/rules/source-store-deploy-boundary.md`'s Task Siting subsection, a cross-repository
correction is recorded as a durable owner record here rather than attempted as a direct edit
from this repository.

## Durable anchor for the corrected behavior

- `scripts/setup-sapience-mcp.sh`'s `process_capture_set()` function (the seed-if-absent `on`
  branch and its header comment).
- The amended `### Capture/Activation Reconciliation` subsection of
  `agent-system/extensions/sapience/context/project/sapience/domain/per-repo-scoping.md`
  (dated amendment note, 2026-12-05), which states the same precedence in full.

## If line 250 no longer carries that sentence

Re-locate the claim by content within the "Adding a repository" section — it may have moved
within the file without the correction having been made. If the claim is already gone entirely
(for example because someone already corrected it independently), treat this handover as
discharged; no further action is needed.
