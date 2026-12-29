# Git Extension

User-only git surfaces extracted from core: `/slice`, `/please`, and `/tag`, their scripts and
test suites, the `/please` mint hook, the `skill-tag` skill, and the `/slice`-only contract
documents. This extension holds exactly the **exception-granting mint path** for the agent
system's "no agent ever pushes" prohibition; the enforcement of that prohibition stays in core
and is unconditionally registered, independent of whether this extension is loaded.

## Membership

- `commands/slice.md`, `commands/please.md`, `commands/tag.md`
- `scripts/slice-series.sh`, `scripts/slice-greenness.sh`, `scripts/slice-gate-forecast.sh`,
  `scripts/slice-ci-tracker.sh`
- `scripts/tests/test-slice-series.sh`, `scripts/tests/test-slice-greenness.sh`,
  `scripts/tests/test-slice-gate-forecast.sh`, `scripts/tests/test-slice-ci-tracker.sh`,
  `scripts/tests/test-please-grant.sh`
- `hooks/please-grant.sh` (the sole mint path for every grant type `/please`, `/tag`, `/pr`,
  `/slice --pr`, and `/slice --stack` issue)
- `skills/skill-tag/SKILL.md`
- `context/contracts/slice-greenness-check.md`, `context/contracts/slice-ci-tracker.md`,
  `context/contracts/slice-landing-modes.md`, `context/contracts/slice-pr-body-contract.md`

Every moved surface keeps the flat deployed path it had in core: no consumer reference was
rewritten.

## Landing Modes

`/slice` names its landing mode with `--pr` (push every ready slice's branch, open its request)
or `--stack` (build every ready slice as a local branch chained on its predecessor, fast-forward
the LOCAL target onto the last of them, push no slice branch, and name one further typed line —
`/slice --stack` — which performs the one push this mode ever makes, for the target itself).
With neither named, the mode is resolved per landing line — the `(work ref, target)` pair — from
an in-flight series on that line, then the line's declared mode, then the remembered record,
then `pr`: the
in-flight-series candidate set is built by probing every declared `landing_lines` entry with
`slice-series.sh series-find --work-ref <ref> --target <remote>/<branch>`, and the remembered
mode itself is read and written through the keyed `landing-mode get/set --work-ref <ref> --target
<remote>/<branch>` accessors — never the bare, work-ref-only form — so a `--pr` series against one
target and a `--stack` series against another coexist from the same work ref. Both modes cut a
tree the same way;
they differ only in what is pushed. The flag spells `--stack` while the STORED value in both
durable stores stays `"squash"` — a flag-only rename, so no series document or preference record
written before it becomes unloadable. See `context/contracts/slice-landing-modes.md` for the full
model: what each mode pushes, under what grant, and what marks a slice merged.

`/slice --config` sets where each mode draws from and lands: it asks, in one pass, the line
`--stack` lands on, where `--pr` takes its commits from and the line `--pr` submits to, and
`slice-series.sh config set` writes the answers into the repository's `landing_lines`
declaration, leaving the rest of `.claude-extensions.json` untouched. A flagged `/slice` whose
mode is undeclared asks the same questions once; after that its target is printed, never asked.
`--config` builds nothing, pushes nothing and mints no grant.

A `--pr` series can also be *promoted*. When the target's declared `landing_lines` entry names
another declared line as its `source`, the series' slices are that line's own first-parent
commits: `slice-series.sh promote` proposes them, `build` creates each slice branch at the
existing commit and writes no commit object, and a slice is merged when its commit is in the
target's ancestry. The declaration is the only trigger — no flag — so what a stack line tested
is what a release line reviews, and a repository declaring no `source` cuts from the work ref.

Both modes have their own grant class now. `--stack`'s single target push is authorized by a
dedicated `push_slice_stack` class — `please-grant.sh`'s fifth mint prefix, a typed
`/slice --stack` — exactly ONE non-force grant, bound to the target's own live tip. `--pr`'s
per-slice pushes are authorized by the series-scoped `push_slice_series` class — the fourth mint
prefix, a typed `/slice --pr` — one grant per unmerged slice of the one in-flight series, each
bound to that series' `slice/<series_id>/*` ref pattern and to its pin (the pinned work commit,
or a promoted series' pinned source commit), consumed one at a time. `/slice` itself performs every one of those pushes, inside the typed invocation
that minted the grant, reporting each result and never retrying with force. The "no agent ever
pushes" enforcement in core is untouched by either mode — only a literally typed `/slice --pr`
or `/slice --stack` mints anything, and the guard still enforces every push it ever performs.

## Reference Direction

1. **Core never hard-paths an extension file.** Every reference from a core-owned file into a
   moved surface is either removed or converted to an existence-guarded, deployed-path-first
   resolution that degrades to a skip (never a failure) when this extension is absent. Core's own
   regression coverage for the surfaces that stay (`guard-git-push.sh`,
   `guard-destructive-git.sh`, `push-grant-lib.sh`, `git-push-granted.sh`) holds no reference into
   this extension.
2. **An extension may reference core at the flat deployed path** (`.claude/scripts/...`,
   `.claude/hooks/...`), and, in a source-store-only checkout, through a deployed-path-first
   two-candidate resolution with an `$EXT_ROOT/core/...` fallback. This direction is allowed and
   is how the moved test suites reach `guard-git-push.sh`, `push-grant-lib.sh`, and
   `lib/common.sh`.
3. **A core-owned data row naming an extension suite is not a dependency.**
   `scripts/tests/suite-classification.data` is core-owned but covers every extension's suites
   once they land in the merged deployed tests directory; the three rows for the suites this
   extension owns stay in core unchanged.

## Unloading This Extension

Unloading removes the `/slice`, `/please`, and `/tag` commands, the `skill-tag` skill, and the
`please-grant.sh` hook registration. The push-prohibition enforcement
(`guard-git-push.sh`/`guard-destructive-git.sh`/`push-grant-lib.sh`/`git-push-granted.sh`) stays
present and registered in core regardless of this extension's load state — the block never
depends on the mint path being available.

The honest second consequence, stated here rather than left implicit: `please-grant.sh` is the
**sole mint path for every grant type**, not only `/please`'s push exception and `/tag`'s release
path. Unloading this extension also removes the `/please`-mediated exemption for
`guard-destructive-git.sh`'s narrower classes — a foreign `stash pop`/`apply`, or an
operator-requested `reset --hard`/`clean -fd` override. This is the correct trade: unloading the
extension makes the posture strictly more conservative, never less.
