# Solver Extension

SMT solver development support (z3 and cvc5) with constraint-pattern guidance for Python
bindings.

## Overview

| Task Type | Agent | Purpose |
|-----------|-------|---------|
| `solver` | solver-research-agent | SMT solver (z3, cvc5) theory and API research |
| `solver` | solver-implementation-agent | SMT solver (z3, cvc5) constraint implementation |

A repository whose `.claude-extensions.json` still carries a `z3` key keeps dispatching through
the manifest's duplicate `z3` routing key (see Installation below); a new task description
naming `z3` resolves through `keyword_overrides.solver.aliases`.

## Installation

Loaded via the extension picker. Once loaded, `solver` becomes a recognized task type; `z3`
remains a recognized alias of it.

**A repository whose `.claude-extensions.json` carries a `z3` key** has an orphaned key once the
source directory is named `solver` -- `scripts/check-consumer-freshness.sh` detects digest
staleness for a still-registered extension, and it has no repair path for a key that resolves
nowhere. The one-time action: uninstall the `z3` entry, then load `solver` through the extension
picker (or `bash .claude/scripts/deploy-headless.sh`). A task record that already carries
`task_type: "z3"` stays dispatchable through the manifest's duplicate `z3` routing key regardless
of when this action happens; a new task description naming `z3` resolves through
`keyword_overrides.solver.aliases` either way.

## Commands

No dedicated commands. Use the core research, plan, and implement phases (dispatched via
`/orchestrate`) with `task_type: "solver"` (or the `z3` alias).

## Skill-Agent Mapping

| Skill | Agent | Purpose |
|-------|-------|---------|
| skill-solver-research | solver-research-agent | SMT solver (z3, cvc5) research |
| skill-solver-implementation | solver-implementation-agent | SMT solver (z3, cvc5) constraint implementation |

## Language Routing

| Task Type | Research Tools | Implementation Tools |
|-----------|----------------|---------------------|
| `solver` | WebSearch, WebFetch, Read | Read, Write, Edit, Bash (python, z3, cvc5) |

## Cloud Offload Scripts

Provision a rented machine, build one Lake target there, and bring its outputs home into the
local Lake cache -- see `context/project/solver/domain/cloud-offload.md` for the full mechanism.

| Script | Purpose |
|--------|---------|
| `scripts/solver-offload-preflight.sh` | Checks every provisioning precondition, never assumes |
| `scripts/solver-offload-run.sh` | The resumable 8-step transport with guaranteed disposal |
| `scripts/solver-offload-reap.sh` | Label-scoped disposal from the durable run record, scoped to the caller's own run records unless a `run_id` or `--all` is given |
| `scripts/solver-offload-snapshot.sh` | Creates, finds, and prunes the warm dependency image |
| `scripts/solver-offload-ledger.sh` | Annotates a run's own record with its cost state and load, renders the ledger view, and checks one caller's recorded spend against the cumulative ceiling |
| `scripts/solver-offload-estimate.sh` | Labelled range estimate and break-even, never a fabricated number |
| `scripts/lib/solver-offload-cost-lib.sh` | Price-table lookup, staleness check, and cost arithmetic |
| `scripts/lib/solver-offload-provider.sh` | Provider-agnostic dispatcher and contract assertion |
| `scripts/lib/solver-offload-provider-hetzner.sh` | The one adapter naming any provider particular |
| `scripts/lib/solver-offload-guard-lib.sh` | The root-package guard (remote derivation, local content-identity check) |
| `scripts/lib/solver-offload-runstate-lib.sh` | Durable, atomically-written run records |
| `scripts/lib/solver-offload-toolchain-lib.sh` | Resolves `lake` through the target repo's own pin |
| `scripts/lib/solver-offload-fingerprint-lib.sh` | The native-building-set digest for snapshot reuse |

## Context Tree

| File | Registration description | Review conclusion |
|------|---------------------------|--------------------|
| `context/project/solver/README.md` | Context index covering both backends and every file below | Reviewed again for the Cloud Offload note: "every file below" still holds generically (the note is now indexed below it); the row needed no change |
| `context/project/solver/domain/cloud-offload.md` | The cloud offload transport: provider adapter seam, two-sided root-package guard, a whole-closure dependency fingerprint deciding warm-snapshot reuse with its own stamped recipe version, resumable nine-step run script accepting one or several repeated --target flags (one provision/teardown and one hourly minimum for the whole list, via a single multi-target lake build invocation) with its post-unstage replay gate (all-or-nothing across the full target list) and batch mode (a caller-supplied, memory-calibrated module partition, run-scoped rather than per-target, keep-going on a batch failure so staging runs after every batch and once more as the final reconciliation, names the failed modules, and brings home whatever built) with its first-batch spend gate (a caller-declared success predicate, never inferred, evaluated between a split first and second remote dispatch under the build sentinel's own bounded-poll/deadline idiom, refusing on a non-zero exit or a deadline expiry by destroying the machine immediately and staging nothing, recorded as a durable PREDICATE-REFUSED outcome distinct from a completed run or a transport failure, and documented as catching only a uniformly-broken target the declared first batch reveals, never a later-only or unrepresentative-first-batch failure), local-staleness and cross-machine trace diagnostics, and unconditional remote evidence capture riding on every build, label-scoped disposal (with a type-scoped snapshot exclusion keeping a warm image out of the automatic destroy path) and the reaper's ownership rule (three modes keyed on each run record's owner stamp), the lifetime and disposal-owner specification (a warm machine's lifetime is its own creating process's, with the EXIT-trap-routed dispose_owned_by_label as sole disposal owner, no keep-warm/no-destroy escape of any kind, and solver-offload-ledger.sh view's overlapping-run-record report as the observability gating the deferred live attach/detach lease), the takeover procedure for a run whose driver died (finding an abandoned run, what the record's host_ip and build_dispatched_at fields say before any live call, --attach as a second process becoming the run's new disposal owner versus solver-offload-reap.sh --fetch bringing home what is staged and ending the run there, a deadline expiry salvaging whatever already staged before destroying rather than discarding it, what a failed fetch leaves behind, and the bounded destroy retry that survives one transient provider-side failure), warm image, the remote memory profile (swap provisioning, the assert-after-create decision, the thread lever's bounded framing, and the still-open wide-multi-target memory question), the cost model (price table, cost library, ledger, estimator with membership-matched, never-divided multi-target cost attribution, the explicit cost state every close leaves on a run record, and the cumulative ceiling check run before each rental), cross-machine freshness (the native dynlib content-hash mechanism, the LAKE_ARTIFACT_CACHE 2x2, four refusal shapes with the local-staleness and cross-machine comparisons kept apart, the tier measured on a real control with both differing dynlib hash pairs, what the remote probe captures independently of the key, platformIndependent as the mechanism adopted in the consuming repository with its narrowed assertion and its discriminating measurement, where a replay is read from, seed-pinning as designed, verified on a synthetic pair and untaken, the conditional replay ceiling, and the module-set divergence named as a separate excluded cause), and the toolchain's own caveats, and the standing sweep (a fourth teardown site reconciling every open run record against the remote's own build-done sentinel into four ruled states -- build ended, over its ceiling, still building under its ceiling, and address unknown or unreachable -- never from age, gated on an owner-only policy switch that ships off, routing every destroy through the reaper rather than a second disposal path, run on a schedule by a systemd user timer, with the accepted no-laptop residual stated plainly, and an over-ceiling stop aimed at deterministically-named handles -- the dispatch's own process group and each active batch's own containment boundary -- never at a command line, with a named report line and no fallback to a command-line match for a run carrying no recorded dispatch handle), and per-batch wall-time and memory limits (an optional `wall_limit_s`/`memory_limit_bytes` pair per batch, each giving that one batch its own systemd-unit or process-group containment boundary -- selected once per run by a capability probe, with a `setsid`+`timeout` fallback that leaves memory unenforced and says so -- plus a periodic memory/swap sampler feeding a sustained-exhaustion thrashing verdict checked at every point the driver already waits on the remote, stopping only the fired batch through its own containment, matching the standing sweep's own handle-based stop rather than any command-line match, and recording its wall time, peak memory, peak swap and outcome with the two kernel-OOM classes pinned apart by whether a limit was declared, never by timing) | Reviewed against the new Lifetime and Disposal-Owner Specification section: the row's enumeration named disposal (dispose_owned_by_label, the reaper's ownership rule) but nothing about a warm machine's own LIFETIME bound or the ledger's overlap-observability mechanism gating the deferred lease. Amended to add both, immediately after the reaper's ownership rule and before the warm image. Every other named subject is unaffected and remains correctly named. Reviewed again against the first-batch spend gate: the row's batch-mode clause named keep-going and the single staging call but nothing about a declared success predicate able to refuse BEFORE the remaining batches ship. Amended to add the spend-gate clause immediately after batch mode's own clause; the Lifetime and Disposal-Owner Specification clause already in this cell needed no further change, since the gate shortens that same sequence to destroy rather than adding a new disposal path. Reviewed again against the takeover procedure (--attach, solver-offload-reap.sh --fetch, per-batch staging, the deadline-salvage decision, and the bounded destroy retry): the row's batch-mode clause described a single unconditional staging call, now stale against per-batch staging, and the enumeration named neither --attach/--fetch nor the deadline-salvage/destroy-retry behaviors at all. Amended the batch-mode clause's own wording and added a new takeover-procedure clause immediately after the Lifetime and Disposal-Owner Specification clause; every other named subject is unaffected and remains correctly named. Reviewed again against the standing sweep section: the row's enumeration named no fourth teardown site at all. Amended to add the standing-sweep clause immediately after the toolchain's-own-caveats clause, naming its four ruled states, the owner-only destroy switch, the reaper-routed disposal, the systemd timer, and the accepted no-laptop residual; every other named subject is unaffected and remains correctly named. The row's own enumeration now also names the optional per-batch key pair, the systemd-unit/process-group containment choice with its fallback's own unenforced-memory caveat, the thrashing verdict, the per-batch (never whole-run) stop, and the declared-limit-based pinning of the two kernel-OOM outcome classes -- the description is accurate against the current content. Reviewed again against the targeted-stop rewrite: the row's standing-sweep clause asserted the over-ceiling stop as a whole-run command-line match, which the rewritten content makes false. Amended the standing-sweep clause to name the handle-based stop and its no-handle report line, and amended the per-batch clause's own contrast accordingly; every other named subject is unaffected and remains correctly named |
| `context/project/solver/domain/offload-pricing.md` | The cloud offload price table's schema: provenance fields on every entry, the read-the-API-not-the-page rule, the non-wants, and why the ledger is the only machine-readable spend record | New file; no existing registration description to review |
| `context/project/solver/domain/offload-authorization.md` | The cloud offload authorization ladder: the policy file (standing per-run ceiling, cumulative ceiling, default shape, default solving site), the `--offload-ceiling` and `--solve-local` per-invocation overrides, the 2026-12-10 default-solve-site ruling and its five surfaces (the policy field, the dispatch block, the explicit ask, a plan's per-phase annotation, which cannot bring solving back here, and the guard hook that refuses a local solve), under-ceiling vs. over-ceiling behavior (the over-ceiling arm always records the candidate, then either parks with a blocking `user_decision` or leaves the solve owed), the cumulative ceiling the transport itself checks before each rental (what the campaign is, where a refusal lands, and how the two ceilings differ in what holds them), D1's obligation-scoped `.decisions.json` amendment that keeps a one-time authorization from reading as a standing blank cheque, and where the cross-task cloud-offload advisory sits in this ladder (informational input to the agent's own decision, never raising the ceiling, mandating a rental, or substituting for the over-ceiling park-and-ask step), and the in-run ceiling (enforced in code, during the rental itself, by both the driver's own build-poll loops and the standing sweep between runs, reading `ceiling_usd_in_force` as the value actually in force, never adding a third outcome or a local-fallback arm to the ladder) | Reviewed against the new cross-task advisory subsection: the row's enumeration covered the ladder's own standing mechanisms but not where a cross-task advisory (now also carried in `<solver-cloud-context>`) sits relative to them. Amended to add it, naming its place (informational input, below the default-site resolution, above nothing) and its three non-effects (never raises the ceiling, never mandates a rental, never substitutes for the over-ceiling park-and-ask step). Every other named subject, including the fourth-surface and cumulative-ceiling amendments from the prior round, is unaffected and remains correctly named. Reviewed again against the in-run ceiling subsection: the row's enumeration described the cumulative ceiling but nothing about a per-run ceiling now enforced in code during the rental itself. Amended to add the in-run-ceiling clause naming `ceiling_usd_in_force` and the unchanged ladder outcomes; every other named subject is unaffected and remains correctly named |
| `context/project/solver/domain/no-offload-command-decision.md` | Decision record: why cloud offload is reached implicitly rather than through a dedicated command, and the ground established for that choice | New file; no existing registration description to review |
| `context/project/solver/domain/warm-queue-collection-decision.md` | Decision record: cross-task collection of cloud-sited solving targets happens in a harvester script plus the dispatch composer, never the orchestrator lead's own turn loop, the merged value is advisory only, the account's dedicated-vCPU ceiling makes this a serial queue on one machine, a warm machine's lifetime and EXIT-trap disposal owner are specified, and the live attach/detach warm lease is deferred and gated on an observed cross-task overlap | New file; no existing registration description to review |
| `context/project/solver/domain/solver-apis.md` | z3 and cvc5 Python API reference and examples | Updated to cover both backends plus SMT-LIB2 as the shared exchange target, keeping the full z3 API content |
| `context/project/solver/domain/smt-patterns.md` | SMT-LIB patterns and tactics for both backends, with cvc5 equivalents given where they exist | Updated to state explicitly which z3 tactics have no cvc5 equivalent rather than implying full parity |
| `context/project/solver/domain/backend-selection.md` | How to choose a backend when the host admits a choice, and the non-transferability of benchmark figures across backends | New file; no existing registration description to review |
| `context/project/solver/patterns/constraint-generation.md` | Constraint building patterns, applicable to either backend | Updated to generalise across both backends; every encoding pattern kept, none removed |
| `context/project/solver/patterns/bitvector-operations.md` | BitVec state manipulation patterns, applicable to either backend | Updated to generalise across both backends; every encoding pattern kept, none removed |
| `context/project/solver/patterns/quantifier-instantiation.md` | E-matching, MBQI, CEGQI, enumerative instantiation, and finite model finding: what each strategy is for | New file; no prior registration description |
| `context/project/solver/patterns/resource-limits.md` | Resource-unit measurement (z3 `rlimit`; cvc5 `rlimit`/`tlimit` and their `-per` forms) preferred over wall time, with explicit cross-backend non-comparability | New file; no prior registration description |

## Key Patterns

- **Solver**: `z3.Solver()` / cvc5's native `Solver` or the `cvc5.pythonic` compatibility layer
  for constraint solving — see `context/project/solver/domain/solver-apis.md`.
- **BitVec**: for finite-domain state representation, shared theory across both backends.
- **Incremental solving**: `push()`/`pop()` for efficiency when testing multiple constraints.
- **Simplification**: `simplify(expr)` (z3) / `solver.simplify(term)` (cvc5) before adding to
  solver.
- **Optimization**: `z3.Optimize()` for objective functions; see
  `context/project/solver/domain/solver-apis.md` for cvc5's less uniformly wrapped optimization
  support.
- **Quantifier instantiation**: E-matching, MBQI, CEGQI, enumerative instantiation, and finite
  model finding — see `context/project/solver/patterns/quantifier-instantiation.md` for what each
  is for.
- **Resource budgeting**: prefer `rlimit`/`tlimit` over wall-clock time; the two backends' units
  are not comparable to each other — see
  `context/project/solver/patterns/resource-limits.md`.
- **Theory exploration**: Prefer ground terms; use quantifiers sparingly.

## Common Operations

```python
import z3

s = z3.Solver()
x, y = z3.Ints('x y')
s.add(x + y == 10, x > 0, y > 0)
if s.check() == z3.sat:
    print(s.model())
```

```python
from cvc5.pythonic import Solver, Int, sat

s = Solver()
x, y = Int('x'), Int('y')
s.add(x + y == 10, x > 0, y > 0)
if s.check() == sat:
    print(s.model())
```

## References

- [Z3 Documentation](https://microsoft.github.io/z3guide/)
- [Z3 Python bindings](https://z3prover.github.io/api/html/namespacez3py.html)
- [cvc5 Documentation](https://cvc5.github.io/)
- [cvc5 Python API](https://cvc5.github.io/docs/cvc5-1.1.1/api/python/python.html)
- [SMT-LIB standard](https://smt-lib.org/)
