# Research Report: Cloud as the Default Solving Site

**Task**: 806 - Make the cloud the default solving site, with local solving asked for explicitly
**Started**: 2026-12-10T23:56:00Z
**Completed**: 2026-12-11T00:22:00Z
**Effort**: Medium (one implement round, 4-6 phases; one hard gate collision to budget for)
**Dependencies**: The transport task ("Make an offloaded solve replay locally instead of re-solving") — **DISCHARGED**, see Finding 1
**Sources/Inputs**:
- Source store: `agent-system/extensions/solver/**`, `agent-system/extensions/core/**`
- Deployed mirror: `.claude/scripts/lib/solver-offload-policy-lib.sh`, `.claude/context/project/solver/domain/offload-policy.json`
- `specs/state.json`, `git log` on `offload-policy.json`
- Direct machine probes of `parse-command-args.sh` and `measure-eager-context.sh`
**Artifacts**:
- `specs/806_solver_cloud_default_solve_site/reports/01_cloud-default-solve-site.md`
**Standards**: report-format.md, subagent-return.md, source-store-deploy-boundary.md

## Executive Summary

- **The stated blocker is already discharged.** The dispatch description asserts "the ceiling is
  held at 0 until then; this task must not raise it." Live state contradicts both halves: the
  transport task is `status: completed`, commit `546ae650a` ("restore the authorized ceiling and
  redeploy") already set `ceiling_usd` back to `5.00` in both the source store and the deployed
  mirror, and the replay gate it was waiting on exists (`solver-offload-run.sh`'s `verify` step)
  with its own negative control (`test-solver-offload-replay-gate.sh`). There is nothing at 0 to
  raise, and a cloud mandate no longer produces the ruled-against both-machines-solve outcome.
- **The precedent requirement (3) is told to copy does not work.** Machine-checked:
  `--offload-ceiling` is dead from the user's command line. `parse-command-args.sh` has no parse
  arm and exports no `OFFLOAD_CEILING_FLAG`, so `commands/orchestrate.md`'s
  `{OFFLOAD_CEILING_FLAG}` placeholder resolves to nothing — and the unrecognized text leaks
  into `FOCUS_PROMPT`, which is injected into every dispatch file as a `User focus:` block. The
  chain works only from `orchestrate-cycle-plan.sh` downward.
- **`--local-solve` is an unusable flag name; `--solve-local` is safe.** `parse-command-args.sh`
  matches `--local` with an unanchored regex shared across every command, so `--local-solve`
  sets `/meta`'s `LOCAL_FLAG=true` and is mangled to `-solve` in the focus prompt. Probed both.
- **One hard gate collision is certain to fire.** Gate 20's per-file ceilings
  (`ORCHESTRATOR_BUDGET_GATE_MODE=hard` by default) leave **161 B** of headroom on
  `commands/orchestrate.md` and **143 B** on `skills/skill-orchestrate/SKILL.md`. A new flag
  needs a row in the first (the existing `--offload-ceiling` row is 338 B) and two lines in the
  second. Neither fits.
- **Recommended shape**: a `default_solve_site` field (`"cloud"`/`"local"`), an independently
  failing reader `solver_offload_default_solve_site()` that does **not** invalidate the whole
  policy on a bad value, a three-branch render in `solver_cloud_context`, and a `--solve-local`
  flag threaded the full six-site chain — including the `parse-command-args.sh` arm the ceiling
  flag never got.
- **Declared `file_scope` is three files short** of what requirement (3) actually needs.

## Context & Scope

Researched: what the four surfaces named in the description actually say at the live revision,
whether the stated dependency still binds, and what the real cost of each of the four build
items is. Not researched: the transport itself, the preflight default shape, the swallowed
provider diagnostic (all explicitly out of scope).

Live surfaces read in full: `offload-policy.json`, `solver-offload-policy-lib.sh`,
`offload-authorization.md`, `no-offload-command-decision.md`, the `solver_cloud_context` block
(`orchestrate-build-dispatch.sh:675-722`, render at `:1428-1431`), Group 31 of
`test-orchestrate-build-dispatch.sh`, `test-solver-offload-policy.sh`, and the full
`--offload-ceiling` threading chain.

## Findings

### Finding 1 — The stated dependency is discharged and the ceiling-0 premise is stale

Re-derived against live code, not carried from the description:

| Description's claim | Live state |
|---|---|
| "The ceiling is held at 0 until then" | `ceiling_usd: 5.00`, source store **and** deployed mirror |
| "this task must not raise it" | Moot — nothing is at 0 |
| "the restoration of the standing 5.00 belongs to whichever round observes a replay" | Already done: `546ae650a` |
| "DEPENDS ON the transport task" | Transport task is `status: completed` in `specs/state.json` |

`git log` on the policy file, oldest to newest: `119743d6c` (policy file created) →
`1645123ef` ("hold the offload ceiling at 0 until the replay lands") → `546ae650a` ("restore the
authorized ceiling and redeploy"). The replay gate is real:
`solver-offload-run.sh`'s `verify` step runs `lake build --no-build` inside the unstage lock and
fails the run when returned artifacts are not already up to date locally, and
`test-solver-offload-replay-gate.sh` is the three-case negative control that keeps it honest.

**Consequence for this task**: the reason a cloud mandate was dangerous no longer holds. The
mandate can be written as a mandate, not as aspiration behind a 0 ceiling.

### Finding 2 — `--offload-ceiling` is dead from the command line (machine-checked)

The description calls `--offload-ceiling` the precedent for requirement (3): "as
`--offload-ceiling` already overrides the ceiling for one invocation without sticky state". It
does not, from where a user types.

Probe (`parse-command-args.sh`, live):

```
$ source .claude/scripts/parse-command-args.sh "806 --offload-ceiling 2.50"
TASK_NUMBERS=[806]
FOCUS_PROMPT=[--offload-ceiling 2.50]
OFFLOAD_CEILING_FLAG=[<unset>]
```

Two distinct defects:

1. **No parse arm.** `parse-command-args.sh` contains no `offload` string at all (grep: zero
   hits), and its `export` line (`:192`) lists no `OFFLOAD_CEILING_FLAG`. The
   `{OFFLOAD_CEILING_FLAG}` placeholders in `commands/orchestrate.md:310` and `:327` therefore
   have no populated source. The downstream chain —
   `skill-orchestrate/SKILL.md:29,79` → `orchestrate-cycle-plan.sh:444,466,4168` →
   `orchestrate-build-dispatch.sh:274,300,698-700` — is fully wired and tested (Group 31 Case 4
   passes by invoking the script directly with the flag), which is exactly why the hole at the
   top went unnoticed.
2. **Focus-prompt leak.** Step 5's strip list (`:163-183`) removes only the boolean flags it
   knows. An unrecognized `--offload-ceiling 2.50` survives into `FOCUS_PROMPT`, which
   `orchestrate-cycle-plan.sh --focus` injects into every dispatched phase's dispatch file as a
   labelled `User focus:` block. A user attempting a ceiling override today gets no override and
   a nonsense focus instruction in all three phases.

Fixing this is not optional collateral: requirement (3)'s flag must be parsed at the same site,
and adding a second value-taking flag beside a broken one in the same table is the defect
repeated.

### Finding 3 — Flag naming is constrained by a shared, unanchored `--local` regex

`parse-command-args.sh` is sourced by every command, and `:128` tests
`[[ "$remaining" =~ --local ]]` with no anchoring, feeding `/meta`'s global-default targeting
opt-out. `:173` then strips `s/--local//g`. Probed:

```
"806 --solve-local"  -> LOCAL_FLAG=[false]  FOCUS=[--solve-local]
"806 --local-solve"  -> LOCAL_FLAG=[true]   FOCUS=[-solve]
```

`--local-solve` (and any `--local*` name) is unusable: it silently sets another command's flag
and is mangled by the strip. `--solve-local` is clean on the `LOCAL_FLAG` axis and needs only its
own strip line (a value-less boolean, so a plain `sed 's/--solve-local//g'` suffices — unlike
`--offload-ceiling`, which needs a value-consuming pattern).

### Finding 4 — The policy reader's whole-policy validation must not be extended to the new field

`solver_offload_policy_read()` applies **whole-policy** validation: a missing or non-numeric
`ceiling_usd` makes the entire policy unreadable, and `solver_offload_default_shape()` refuses
too ("never partially trusted" — pinned by `test-solver-offload-policy.sh`'s Case 4 second
assertion).

Requirement (1) demands the opposite posture for the new field: "an absent or malformed value
must leave behaviour exactly as it is today". Today's behaviour with no site field is the
**permissive block rendering** (ceiling + shape + the two-arm ladder), not an empty block. So a
malformed `default_solve_site` must fail *independently* — return 1 from its own reader while
leaving `solver_offload_ceiling_usd` and `solver_offload_default_shape` working. Folding the new
field into `solver_offload_policy_read`'s validation gate would turn a one-character typo in the
new field into "nothing is offloaded", which is a behaviour change, not a degrade-to-today.

### Finding 5 — Gate 20 per-file ceilings will fail the deploy

`verify-deploy.sh:2451-2551`, sub-check C, severity from
`ORCHESTRATOR_BUDGET_GATE_MODE` which defaults to **`hard`** (`:745`).

| File | Ceiling | Live size | Headroom |
|---|---|---|---|
| `commands/orchestrate.md` | 23,500 B | 23,339 B | **161 B** |
| `skills/skill-orchestrate/SKILL.md` | 25,500 B | 25,357 B | **143 B** |

For scale: the existing `--offload-ceiling` Options-table row is **338 B** on one line; the
`args:` string at `:310` is already 424 B and a new `solve_local_flag={...}` token adds ~30 B
there plus ~35 B in the JSON block at `:327`. In `SKILL.md`, a setup-list entry (~80 B) plus a
`nohup` passthrough line (~75 B) also exceeds 143 B.

The separate eager-load sub-check is **not** the binding constraint: measured live at 78,768 B
against a baseline of 79,900 B (1,132 B headroom), and neither of these two files is in the
eager channel. Note that `orchestrator-context-budget.json`'s stored `measured_bytes`
(23,020 / 25,172 / 78,768) are stale for the two per-file entries; the gate measures live.

Two ways through, both needing explicit authoring work in the plan: (a) trim both files by more
than the addition costs (the config's own `_comment` records this being done successfully
before, by relocating duplicated detail behind pointers into
`docs/architecture/orchestrate-state-machine.md`); or (b) a reviewed ceiling move recorded in
the config's derivation ledger in its documented house style — "a date plus a short descriptive
decision name, never a bare task number" (quoted from `verify-deploy.sh:2535`).

### Finding 6 — Declared `file_scope` is three files short

`specs/state.json` declares six paths for this task. Requirement (3) cannot be delivered within
them. The full edit set:

| File | Declared? | Why |
|---|---|---|
| `solver/context/project/solver/domain/offload-policy.json` | yes | new `default_solve_site` field |
| `solver/scripts/lib/solver-offload-policy-lib.sh` | yes | new independent reader |
| `solver/scripts/tests/test-solver-offload-policy.sh` | yes | present/absent/malformed/invalid-value cases |
| `core/scripts/orchestrate-build-dispatch.sh` | yes | three-branch render + `--solve-local` parse arm |
| `core/scripts/tests/test-orchestrate-build-dispatch.sh` | yes | Group 31 extension |
| `solver/context/project/solver/domain/offload-authorization.md` | yes | record the ruling |
| `core/scripts/parse-command-args.sh` | **no** | the only site that can populate the flag (Finding 2) |
| `core/commands/orchestrate.md` | **no** | flag row + two placeholder sites; Gate 20 risk |
| `core/skills/skill-orchestrate/SKILL.md` | **no** | setup-list key + `nohup` passthrough; Gate 20 risk |
| `core/scripts/orchestrate-cycle-plan.sh` | **no** | parse arm + forward (mirrors `:444,466,4168`) |

`file_scope` is descriptive, not filesystem-validated (`rules/state-management.md`), so this is
a scoping note for the plan and for admission, not a blocker.

### Finding 7 — Declared task types, and where the policy is actually read from

`solver_cloud` is declared in exactly two manifests: `solver/manifest.json:62` (`solver`) and
`lean/manifest.json:128` (`lean4`). Resolution is `routing_lookup_flat` against the **deployed**
`.claude/extensions/*/manifest.json`.

The dispatch builder sources the **deployed** policy lib
(`${SKILL_REPO_ROOT}/.claude/scripts/lib/solver-offload-policy-lib.sh`), which resolves its
default policy path relative to its own location — i.e. `.claude/context/project/.../offload-policy.json`,
the deployed copy. **A policy-field change takes effect only after redeploy.** All three key
files are currently byte-identical between source store and mirror (verified by `diff -q`).

One documentation imprecision found: `commands/orchestrate.md:57` describes the injection as "an
implement-phase `solver_cloud_context` injection", but the block is not phase-gated in code — it
renders for research and plan dispatches too.

### Finding 8 — The no-command decision record is not violated by a flag

`no-offload-command-decision.md` rejects a dedicated offload *command*, with the rationale that
the solving agent is better placed than the user to judge, and that the
`user_decision` / `pending_ask_user[]` relay already covers "park the question". A
`/orchestrate` flag is the `--offload-ceiling` precedent, not a command: the record stands
untouched and needs no revision. Its rationale 1 ("the injected block states ... what is already
authorized") remains accurate after the change, since the block gains a site statement rather
than losing an authorization statement.

### Generated/Derived Companion Surfaces

`.claude-extensions.json` declares no `coupled_generated_surfaces` array, so the baseline
consult is a no-op here; the following were found by reading generators directly.

| Surface | Owning generator | Hand-authored region that survives regeneration |
|---|---|---|
| `agent-system/extensions/solver/index-entries.json` → the `line_count` of the `project/solver/domain/offload-authorization.md` entry (currently `83`, which matches the live `wc -l`) | `generate-context-line-counts.sh --write --only <path>` (narrowed form; sweeps a sibling's drift otherwise) | **Yes** — `load_when`, `topics`, `domain`, `summary` on the same entry are hand-authored and untouched by the generator. Note its `load_when.task_types` is `["solver","z3"]`, which does **not** include `lean4` even though `lean/manifest.json` declares `solver_cloud` for `lean4`. |
| `.claude/**` (entire deployed mirror: policy json, policy lib, dispatch builder, command doc, SKILL.md, `extensions/*/manifest.json`) | `deploy-headless.sh` | Not applicable — the mirror is disposable; `.syncprotect` at project root is the only exclusion surface |
| `.claude/context/index.json` | regenerated from every extension's `index-entries.json` on deploy | Not applicable — fully derived |
| `specs/TODO.md` | `generate-todo.sh` from `specs/state.json` | Not applicable — fully derived |
| `orchestrator-context-budget.json` `measured_bytes` for the two per-file entries | measured live by `verify-deploy.sh` Gate 20; the stored values are a stale record | **Yes** — `ceiling_bytes`, `derivation`, and the `_comment` ledger are hand-authored and reviewed |

No change is needed to `solver/README.md` or `solver/EXTENSION.md`: neither gains or loses a
context file (EXTENSION.md does not list `offload-authorization.md` at all), and README's row
for it describes the ladder at a granularity the new field does not contradict — though its row
text may be worth one clause.

## Decisions

- **D1 — Treat the transport dependency as discharged and proceed with a real mandate.** Finding
  1 is machine-checkable (completed status, the restore commit, the gate and its negative
  control all present). Writing the mandate behind a hypothetical 0 ceiling, as the description
  anticipates, would encode a state that no longer exists.
- **D2 — Field name `default_solve_site`, values `"cloud"` | `"local"`, no third value.** Matches
  the description's own phrase ("the default solving site"), reads correctly beside
  `default_shape`, and the closed two-value allowlist is what makes "malformed" detectable at
  all. Rejected: `solve_site` (loses the "default" that distinguishes standing policy from a
  per-invocation ask), `prefer_cloud: true` (a boolean cannot express a third state and reads as
  a hint rather than a site).
- **D3 — The site reader fails independently of the ceiling/shape readers.** Per Finding 4. An
  unrecognized value returns 1 with a stderr note naming the file and the value (matching the
  malformed-JSON and missing-ceiling precedents, which both write to stderr so a typo is not
  silently invisible), and leaves the other two readers working.
- **D4 — Flag name `--solve-local`, not `--local-solve` or `--local`.** Per Finding 3, probed.
- **D5 — Fix `--offload-ceiling`'s parse hole in the same round.** Not scope creep: it is the
  same `parse-command-args.sh` edit, the same table, and the same strip list that `--solve-local`
  requires, and the description's own framing of requirement (3) presumes the precedent works.
- **D6 — Over-ceiling under a cloud mandate parks and asks; it does not silently solve locally.**
  This is the semantic fix the description asks for ("a ceiling of 0 ... reads as 'never offload'
  rather than 'do not solve anywhere until this is settled'") and it is expressible without
  touching `ceiling_usd` at all: the mandate branch's over-ceiling arm instructs the agent to
  record the candidate and raise the blocking `user_decision`, and states explicitly that
  falling back to a local solve is **not** the remedy — `--solve-local` or the user's
  turn-boundary answer is.

## Recommendations

Implementation order, each step independently green:

1. **`parse-command-args.sh`** — add a value-consuming `--offload-ceiling N` arm exporting
   `OFFLOAD_CEILING_FLAG`, a boolean `--solve-local` arm exporting `SOLVE_LOCAL_FLAG`, both names
   on the `export` line, and both on Step 5's strip list (the ceiling one needs a
   value-consuming pattern, e.g. `s/--offload-ceiling[ ]*[0-9.]*//g`, so the number does not
   survive into `FOCUS_PROMPT`). Pin with probes in the style of this report's Finding 2/3
   probes; `test-force-phases.sh` is the only existing suite that sources this script and is the
   natural host.
2. **Policy field + reader** — add `default_solve_site: "cloud"` to `offload-policy.json` with a
   one-sentence note in its `_header` (the file's existing convention), and
   `solver_offload_default_solve_site()` to the policy lib: read the policy, take
   `.default_solve_site // empty`, accept only `cloud`/`local`, otherwise return 1 with a stderr
   note. Extend `test-solver-offload-policy.sh` with four cases (present-cloud, present-local,
   absent → 1 with no output *and ceiling/shape still readable*, invalid value → 1 with stderr
   naming the value *and ceiling/shape still readable*). The last two assertions are the ones
   that pin D3.
3. **Dispatch render** — three branches in `solver_cloud_context`:
   - site unresolved (absent/invalid, **and** the `--solve-local` flag not given): emit
     today's text **byte-identically**. Pin this with a byte-comparison assertion, not a
     substring one — Group 31 Case 1's existing `assert_contains` checks would pass even if the
     wording drifted.
   - site `cloud`: solving belongs on the rented machine; local solving is the exception and is
     taken only when asked for; a run that solves in both places is a failure. Under the
     ceiling, offload (ordinary agent decision). Over the ceiling, record the candidate and
     raise the blocking `user_decision` — and do **not** solve locally instead (D6).
   - `--solve-local` given (this invocation only, no sticky state): solving stays on this
     machine **because it was explicitly asked for**, with an instruction to say exactly that in
     the artifact/summary. This is what makes the asked-for case distinguishable from a silent
     fallback — the distinguishability lives in the dispatch text plus the artifact instruction.
     The flag wins over a `cloud` site, the same way `--offload-ceiling` wins over the standing
     ceiling, and it never touches `default_shape`.
   Thread `--solve-local` the same five remaining sites `--offload-ceiling` uses, now with the
   top of the chain working: `commands/orchestrate.md` (Options row + the two placeholder sites)
   → `skill-orchestrate/SKILL.md` (setup-list key + `nohup` passthrough) →
   `orchestrate-cycle-plan.sh` (usage + default + parse arm + the `build_args+=` forward) →
   `orchestrate-build-dispatch.sh` (usage + default + parse arm + the conditional read).
4. **Gate 20 budget** — handle this as its own step, before or alongside step 3's doc edits, not
   as an afterthought. Measure first (`stat -c %s` on both files), then either trim or move the
   ceilings with a ledger entry in the config's documented house style. Budget: ~400 B needed in
   `commands/orchestrate.md` against 161 B free, ~155 B in `SKILL.md` against 143 B free. While
   editing `commands/orchestrate.md:57`, also drop the inaccurate "implement-phase" qualifier
   (Finding 7) — a trim, not a growth.
5. **Group 31 extension** — four new cases on the existing stub-policy-lib harness
   (`install_solver_stub_policy_lib` needs a third parameter for the site): cloud-site mandate
   wording present; absent-site output byte-identical to the pre-change block; `--solve-local`
   wording present and attributed to the explicit ask; `--solve-local` on an *undeclared* task
   type still emits nothing (the gating regression guard Case 2 establishes, re-run against the
   new branch). The stub-lib discipline the group's own header states — never the real solver
   extension — must be kept.
6. **`offload-authorization.md`** — a new section recording the ruling of 2026-12-10 (solving
   happens on the cloud; local is the exception, taken only when asked for; a run that solves in
   both places is a failure) and its three surfaces: the policy field, the dispatch block's three
   branches, and `--solve-local`. Amend the existing "Authorization Ladder" section so the
   over-ceiling arm states D6 explicitly. Then run
   `generate-context-line-counts.sh --write --only agent-system/extensions/solver/context/project/solver/domain/offload-authorization.md`
   and commit the `index-entries.json` `line_count` change with it. Consider adding `lean4` to
   that entry's `load_when.task_types` (Finding 7) — small, correct, and in the same file.
7. **Redeploy and verify** — `deploy-headless.sh`, then `verify-deploy.sh` (Gate 20 included).
   The policy change is inert until the mirror is refreshed (Finding 7).

Batching note: `orchestrate-build-dispatch.sh` is shared with task 794 (`not_started`,
phase-overhead) and task 670 (`hold`, two-root contract). A batch containing any pair of these
needs a serializing edge; the admission pass adds one on an unordered overlap.

## Risks & Mitigations

| Risk | Mitigation |
|---|---|
| **Gate 20 fails the deploy** (certain, not speculative — Finding 5) | Step 4 as its own phase with its own green criterion; measure before and after; prefer a trim, and record a ceiling move in the ledger's house style if trimming falls short |
| A cloud mandate **deadlocks** an ordinary build whose estimate exceeds the ceiling, since D6 forbids the silent local fallback | Two escapes already exist and both are named in the block text: `--solve-local` for the operator, and the parked blocking `user_decision` that surfaces at the next turn boundary. The ceiling is 5.00, not 0, so an ordinary Lake build is far under it |
| The "absent → unchanged" claim degrades to a substring check and the today-wording silently drifts | Assert byte-identity of the whole block in the absent-site case, not `assert_contains` on fragments |
| A typo in `default_solve_site` turns into "nothing is offloaded" | D3/Finding 4: independent reader, independent failure, stderr note; pinned by two test assertions that check ceiling/shape still read |
| The flag is added but still dead, repeating Finding 2 | Step 1 is first and is probe-pinned; no later step is green until a command-line probe shows the flag populated |
| Shared-territory conflict on the dispatch builder | Serializing edge via `update-task-status.sh --depends-on-add` at batch time; 670 is on hold and cannot run unforced |
| Policy edit appears to do nothing | Step 7: the dispatch builder reads the **deployed** policy, resolved relative to the deployed lib's own location |

## Context Extension Recommendations

None — this is a `meta` task, and the Stage 4.5 gap pass is omitted for meta tasks by contract.
The domain knowledge this round produced belongs in `offload-authorization.md` (step 6), which
is already an indexed context file, not in a new one.

## Appendix

**Machine probes run (all live, in-repo):**

- `orchestrate-check-dispatch-fresh.sh <task_dir> 1 806` → `FRESH`
- `source parse-command-args.sh "806 --offload-ceiling 2.50"` → `OFFLOAD_CEILING_FLAG` unset,
  `FOCUS_PROMPT=[--offload-ceiling 2.50]`
- `source parse-command-args.sh "806 --solve-local"` → `LOCAL_FLAG=[false]`
- `source parse-command-args.sh "806 --local-solve"` → `LOCAL_FLAG=[true]`, `FOCUS=[-solve]`
- `REPO_ROOT=$(pwd) measure-eager-context.sh --check` → TOTAL 78,768 B / baseline 79,900 B, PASSED
- `stat -c %s` → `commands/orchestrate.md` 23,339 B; `skills/skill-orchestrate/SKILL.md` 25,357 B
- `wc -l offload-authorization.md` → 83 (matches `index-entries.json`'s recorded `line_count`)
- `diff -q` source store vs `.claude/` mirror for the policy lib, the dispatch builder, and the
  command doc → all in sync
- `grep -c offload parse-command-args.sh` → 0

**Key code locations:**

- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh:675-722` (gather),
  `:1428-1431` (render), `:274`/`:300` (flag plumbing)
- `agent-system/extensions/solver/scripts/lib/solver-offload-policy-lib.sh` (three readers)
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh:2750-2880`
  (Group 31)
- `agent-system/extensions/core/scripts/parse-command-args.sh:128` (`--local` regex), `:163-183`
  (strip list), `:192` (exports)
- `agent-system/extensions/core/scripts/verify-deploy.sh:2451-2551` (Gate 20), `:745` (default
  mode `hard`)
- `agent-system/extensions/solver/manifest.json:62`, `agent-system/extensions/lean/manifest.json:128`
  (`solver_cloud` declarations)

**Web search**: none. Every question this round raised was answerable from the repository, and
the two load-bearing claims that most needed checking (Findings 2 and 3) were settled by
executing the script rather than reading it.
