# Research Report: Task #936

**Task**: 936 - Give each task its own challenge snapshot slot, and decide what V4 asserts for a regenerated path
**Started**: 2026-12-29T15:38:00Z
**Completed**: 2026-12-29T15:52:00Z
**Effort**: medium
**Dependencies**: None
**Sources/Inputs**:
- Source store: `agent-system/extensions/lean/scripts/`, `agent-system/extensions/core/scripts/`
- Live consumer repository `/home/benjamin/Projects/Sapience/lean-agents` (both refusals reproduced, both candidate predicates run against real history)
- `agent-system/extensions/core/context/standards/repo-level-declarations.md`
- `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md`
**Artifacts**:
- `specs/936_give_each_task_its_own_challenge_snapshot_slot/reports/01_per-task-challenge-slot-and-v4.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **Both refusals reproduced exactly.** The two refused consumer tasks are **163** (diverged on `Challenge.lean` *and* `LeanAgentsBook/Execution/book.cert.json`) and **166** (`Challenge.lean` alone). Both refuse with exit 12 against `/home/benjamin/Projects/Sapience/lean-agents` at tip `7be4b6d6`. The six other snapshot-taking tasks (164, 167-170, 180) escape only because a landing proof is already recorded at their end commit, so the idempotence no-op skips V4 entirely — the shield is accidental, not a design.
- **A third, previously unnamed defect exists in the V4 exemption itself.** `v4_path_intact()` passes each net-added line to `grep -qxF -- "$added"` as an argv element. The certificate is **one line of 789,386 bytes**; Linux's per-argument limit `MAX_ARG_STRLEN` is **exactly 131,072 bytes** (measured here, independent of `ARG_MAX`=2,097,152), so `grep` dies with *Argument list too long* and the nonzero status is silently read as "not intact". The exemption is mechanically unevaluable for any path carrying a line over 128 KiB, whatever happened to the content.
- **The shared path breaks a second consumer besides V4.** `lean-implementation-agent.md`'s Comparator Preflight 3 hashes the Challenge at the *solution* commit against the manifest's `content_sha256`. Measured: at the tip, neither 163's nor 166's recorded hash matches (both get the single surviving `f21fb9c3…`), so `--compare` would report `challenge_drift` for every task but the newest snapshot-taker. The per-task slot fixes this as well, which strengthens the case for fixing cause (1) at the writer rather than at V4.
- **Recommended design — a per-task slot `Challenge{N}` plus a *two-part* V4 change.** The task's framing ("implement the one [candidate]") is not borne out by measurement: no single one of the three listed candidates covers both causes. Part 1 (**verified pinned anchor**, the task's candidate (b)) covers `Challenge.lean` retroactively and is keyed on the task's own recorded manifest, never on a path name. Part 2 (**declared generated path + structural-pointer survival**, the task's candidate (c) in a *verified* rather than granted form) covers the certificate. Candidate (a), regeneration equality, is rejected on measured cost: the certificate's generator is `books/scripts/certify.sh`, which `lake build`s book modules.
- **One consequence the acceptance criterion does not currently account for**: Part 2 needs one declaration key added to the consumer repo's own `.claude-extensions.json`. A redeploy of the two scripts alone makes **166** pass but leaves **163** refusing on the certificate. See Risks.

## Context & Scope

Two independent causes make `task-landing-verify.sh`'s V4 check refuse tasks whose implementations are complete and verified green, withholding the completion status write.

(1) `lean-challenge-snapshot.sh` writes every task's challenge statements to one shared, repo-root `Challenge.lean`, so each later snapshot wholesale-replaces the earlier task's added lines.

(2) V4's divergence exemption asserts that *every net-added line of the task's own diff survives verbatim at the tip*. A single-line generated artifact has no line granularity, so the exemption degenerates to the blob-equality test it is meant to relax.

Scope of this research: establish which readers resolve the challenge module path and what naming scheme keeps a per-task slot discoverable to each; and decide, on evidence, what V4 should assert for a path a later commit legitimately regenerates. Edit targets remain `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh` and `agent-system/extensions/core/scripts/task-landing-verify.sh` with their tests.

## Findings

### Codebase Patterns

**The readers of the challenge module path — five, cross-checked by two differently-shaped searches.** The enumeration below is the union of a search for the manifest path (`challenge/manifest.json`) and a search for the field/flag names (`challenge_path|challenge_module|challenge-module`), minus docs, vendored fixtures and tests; the observer appears in neither and was found by its own invocation site. Both searches returned the same four script/agent files.

| # | Reader | How it resolves the path | Effect of a per-task slot |
|---|--------|--------------------------|---------------------------|
| 1 | `lean-challenge-observe.sh` (producer call site) | Passes **no** `--challenge-module`; relies on the writer's default. Invokes `"$SNAPSHOT_SCRIPT" "$TASK_NUMBER" "."` at `resting_status=planned` and `--check` thereafter. | **The only reader that must learn the scheme by construction.** Making the writer's *default* per-task leaves this call site untouched. |
| 2 | `lean-challenge-snapshot.sh --check` (`do_check`, lines 330-348) | `challenge_path` + `commit` from the task's own manifest; retrieves bytes via `git show "${commit}:${challenge_path}"`. | Transparent — but see the slot-collision blocker below. |
| 3 | `lean-plan-compliance-check.sh` (lines 317-326) | Joins the manifest's `project_root` + `challenge_path`, fail-silent on absence. | Transparent. |
| 4 | `lean-implementation-agent.md` (lines 445-510) | Reads `.challenge_module`, `.challenge_path`, `.commit`, `.content_sha256` from the manifest; passes `--challenge-module` onward. | Transparent, **and repaired** — Preflight 3's tip-hash check starts passing again (measured below). |
| 5 | `lean-comparator-run.sh` (lines 300-385) | Takes `--challenge-module NAME`; uses it as a Lean module name and synthesises `lakefile.toml` with `[[lean_lib]] name = "$NAME"` when the project does not already declare it. | Transparent for a flat name. |

Four of the five resolve the name from the per-task manifest, so the manifest already *is* the discovery mechanism. Only the observer and a human reader depend on the default being deterministic from the task number.

**The writer's single coupling line** is `CHALLENGE_REL_PATH="${CHALLENGE_MODULE}.lean"` (lean-challenge-snapshot.sh:1148), with a second at the `--dry-run --compile` scratch path (`scratch_file="$scratch_dir/${CHALLENGE_MODULE}.lean"`, line 984). `CHALLENGE_MODULE="Challenge"` is initialised at line 129, *before* `TASK_NUMBER` is parsed (line 161) and validated (line 165).

**V4's exemption predicate** is `v4_path_intact()` (task-landing-verify.sh:425-442): for each path that diverges between the end commit and the tip, it diffs the parent of the task's first commit touching that path against the end commit, and requires each `+` line to be present as a full line in the tip blob.

**The snapshot's own trust model already says the tip copy is not the trust boundary.** From `challenge-snapshot.md`'s "Where the Challenge Is Stored" section: *"The specs-side manifest is a pointer, not the trust boundary: the trust boundary is that `git show <SHA>:<path>` … always retrieves exactly the bytes committed at that SHA regardless of what the working tree or `HEAD` looks like afterward."* This is the stated ground on which a V4 pinned-anchor disposition rests — the design record already holds that losing the tip copy loses nothing.

**Existing declaration surfaces** (`repo-level-declarations.md`): `derived_artifact_probes` (build-free staleness probes, `derived_output_dirs`), `coupled_generated_surfaces` (`trigger_glob` → `generated_paths`, read by `scripts/lib/coupled-surface-lib.sh`'s four `_cgs_*` functions, fail-open on every absence condition), plus five other keys indexed in the standard's Sibling-Key Index. `coupled_generated_surfaces` is today advisory and plan-acceptance-only; `coupled-surface-lib.sh` already has two consumers (`validate-artifact.sh`, `slice-gate-forecast.sh`) and is shaped to take a third.

**Measurements in the consumer repository** (`/home/benjamin/Projects/Sapience/lean-agents`, branch `integration/work`, tip `7be4b6d6`):

| Measurement | Result |
|---|---|
| `task-landing-verify.sh 163 --check` | exit 12; names `Challenge.lean` ← `a14c3798`/`fcba8287`/`ba7433d5` and `LeanAgentsBook/Execution/book.cert.json` ← `b058cdc8` |
| `task-landing-verify.sh 166 --check` | exit 12; names `Challenge.lean` ← five later snapshot commits |
| Tasks 164, 167, 168, 169, 170, 180 | exit 0, every one by *"a landing proof is already recorded for this end commit (no-op)"* |
| Task 166's added `Challenge.lean` lines surviving at tip | **0 of 88** — total, genuine textual loss |
| Task 163/166 pinned retrieval `git show <manifest.commit>:<challenge_path>` hashed against `content_sha256` | **both match** — the trust anchor is intact |
| Task 163/166 **tip** `Challenge.lean` hashed against their `content_sha256` | **both differ** (tip is `f21fb9c3…`) → `--compare` Preflight 3 would report `challenge_drift` |
| `LeanAgentsBook/Execution/book.cert.json` | 1 line, 789,386 bytes |
| Per-argv-element limit, measured by bisection | 131,000 bytes OK; **131,072 bytes fails** with *Argument list too long* |
| Certificate structural leaves, end commit `9a660a19` vs tip | 11,866 vs 11,866; **0 leaf pointers absent at tip**; **exactly 1 value changed**: `/identity` (the certificate's own self-digest) |
| Paths touched by the diverging commit `b058cdc8` | **17, all of them `LeanAgentsBook/*/book.cert.json`** — a clean regeneration signature |
| Deployed `.claude/scripts/` copies of both edit targets vs source store | byte-identical — a redeploy is the only consumer-side step needed for the script half |

### External Resources

None required; the question is entirely internal to this codebase and its consumer repository. No web search was performed.

### Generated/Derived Companion Surfaces

| Surface | Owning generator | Hand-authored region? |
|---|---|---|
| `.claude/scripts/task-landing-verify.sh`, `.claude/scripts/lean-challenge-snapshot.sh`, `.claude/scripts/tests/*` in every consumer repo | the extension loader / `deploy-headless.sh`, from `agent-system/extensions/{core,lean}/` | None — pure mirrors, confirmed byte-identical to source today |
| `specs/TODO.md` | `scripts/generate-todo.sh` from `specs/state.json` | None |
| `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md` | hand-authored design record | **Entirely hand-authored.** Its "Manifest Schema" section (line ~357) records `"challenge_module": "Challenge"` / `"challenge_path": "Challenge.lean"` and its "Where the Challenge Is Stored" section describes the single shared path; both need updating by hand when the slot changes. |
| `agent-system/extensions/core/context/standards/repo-level-declarations.md` | hand-authored standard | **Entirely hand-authored.** Its Sibling-Key Index and the `coupled_generated_surfaces` section's "one asymmetry" paragraph (which states the declaration is plan-acceptance-only and non-blocking) both become inaccurate if that key gains a landing-verification consumer. |
| `/home/benjamin/Projects/Sapience/lean-agents/.claude-extensions.json` | the loader round-trips the whole top-level table; sibling keys survive untouched | **A hand-added sibling key is the intended mechanism** (the standard's "Why `.claude-extensions.json` Survives a Hand-Authored Sibling Key" section). |

No declaration matched any `coupled_generated_surfaces.trigger_glob` — neither repository declares the key at all, so that advisory consult was a fail-open no-op here.

## Recommendations

### R1 — Per-task slot: flat `Challenge{N}`, defaulted after argument parsing

Change `lean-challenge-snapshot.sh:129` from `CHALLENGE_MODULE="Challenge"` to `CHALLENGE_MODULE=""`, and after `TASK_NUMBER` is validated (immediately before or after `PADDED_NUM` is computed at line 161-166) add `[ -n "$CHALLENGE_MODULE" ] || CHALLENGE_MODULE="Challenge${TASK_NUMBER}"`. An explicit `--challenge-module` continues to win.

Why flat rather than `Challenge/Task{N}` (module `Challenge.Task936`):

- `Challenge936` is a single-component Lean identifier, so `CHALLENGE_REL_PATH="${CHALLENGE_MODULE}.lean"` (line 1148), the `--compile` scratch path (line 984), `lakefile_declares_lib`'s `name = "…"` grep (lean-comparator-run.sh:305) and the synthesised `[[lean_lib]] name = "$CHALLENGE_MODULE"` block (line 382) all keep working **unmodified**. A dotted name requires `${CHALLENGE_MODULE//.//}.lean` translation at both writer sites and a dotted `lean_lib` root.
- Deterministic from the task number alone, which is what reader #1 (the observer, which passes no flag) needs.
- Cost: one root-level file per lean4 task — 14 in the consumer repo today. The tidier `Challenge/Task{N}` form is a legitimate alternative at the price of the two path-translation lines above; it is not recommended, because the writer is the only place the module→path mapping is expressed and keeping it a bare suffix keeps that mapping unmistakable.

Neither repo's lakefile globs (`LeanAgents.+`, `LeanAgentsBook.+`, `SF2.*`) match `Challenge*`, so no slot joins a default build target — the same posture `Challenge.lean` has today.

### R2 — Widen `--check`'s resolution exclusion to every challenge slot (blocking prerequisite of R1)

`do_check`'s working-tree walk excludes only the one pinned `challenge_path` (`challenge_abs`) and `.lean` files matching `LEAN_TASK_DIR_PATH_RE` (`^specs/(?:archive/)?[0-9]{3}_[^/]+/`). Per-task slots live at the **project root**, so sibling slots become identifier-resolution candidates and trip the exit-71 "resolves to more than one declaration" check.

This is measured, not hypothetical. Across the consumer repo's 14 manifests, the bare names `lifts`, `onto`, `starts` and `stepLifts` each appear in the `theorem_names` of **three or four different tasks** (163, 167, 168, 169). With slots co-resident at the root, each of those tasks' `--check` would refuse with exit 71 — turning a fix for one refusal into a new refusal for four tasks.

The exclusion should be driven by the same source the slots are: every `challenge_path` recorded by any manifest under `specs/*/challenge/manifest.json` (and `specs/archive/*/…`), unioned with the task's own. A root-level `Challenge[0-9]+\.lean` pattern is the cheaper alternative but re-hardcodes the naming scheme in a second place.

### R3 — V4 Part 1: a verified pinned-anchor disposition

For a diverged path, before refusing, consult the task's own recorded pins — any JSON under `specs/{NNN}_{SLUG}/` carrying a `{commit, <path>, content_sha256}` triple (`challenge/manifest.json` is the only producer today). When the diverged path equals a pin's recorded path **and** `git show <pin.commit>:<path>` still hashes to the pin's `content_sha256`, record disposition `pinned_anchor` and pass.

Why this is not a grant and not path-name-keyed:

- The hash is **recomputed at verification time**; the pin is checked, not trusted. A pin whose anchor no longer retrieves, or whose bytes no longer hash, forgives nothing.
- The script never names `Challenge`. It reads a task-local manifest and takes the path from it. A repository with no manifests gets byte-identical behaviour.
- It cannot forgive an ordinary clobber, because an ordinary file has no pin. The existing negative V4 fixture (`core: hand edit` over `src/a.txt`) is untouched.
- It is **retroactive by construction**, which is what the task's "the design must cover history that already attributes the shared `Challenge.lean` to them" clause requires: tasks 163 and 166 already have manifests, and both pins already verify (measured). It grounds the pass on the design record's own stated trust boundary rather than on a new assertion.

With R1 and R2 in place, no future task's snapshot diverges another's path at all; R3 exists for the history that already did.

### R4 — V4 Part 2: declared generated path **and** structural-pointer survival

For a diverged path that is not pinned, forgive it only when **both** hold:

1. The path matches a repo-level declaration of generator-owned paths (reuse `coupled_generated_surfaces[].generated_paths` via `coupled-surface-lib.sh`, sourced under the same guarded pattern `specs-ignore-lib.sh` already uses at task-landing-verify.sh:175-180, so absence is a fail-open no-op); **and**
2. Nothing structural was dropped: the path parses as the same structured format at the end commit and at the tip, and every structural leaf *pointer* present in the task's version is still present at the tip.

Measured against the live corpus, as the recommendation's soundness requires:

- Certificate, end commit `9a660a19` vs tip: **0 of 11,866 leaf pointers absent**; exactly one *value* changed, `/identity`, the certificate's own self-digest. Under pointer-presence → **forgiven**. Under pointer-presence-*and*-value-equality → still refused. **The rule must therefore be pointer presence, not value equality.** This is the single most important calibration in this report, and it is why a naive "structural leaves survive verbatim" generalisation of the current line rule would not have worked.
- The diverging commit `b058cdc8` touched 17 paths, all `LeanAgentsBook/*/book.cert.json` — so a glob of that shape satisfies (1) cleanly.
- Existing negative V4 fixture: `src/a.txt` matches no declaration → condition (1) fails → still refuses with exit 12. Detection of real loss is preserved.
- A truncated or emptied certificate loses leaf pointers → condition (2) fails → refuses. The declaration alone never forgives.

Candidate (a), regeneration equality, is rejected: the certificate's generator is `books/scripts/certify.sh`, whose own usage documents that it `lake build`s the books' module targets and certifies a dependency graph in topological order. Running it inside a landing predicate would make a git-only, seconds-long postflight check into a Lean build — environment-dependent, non-hermetic, and outside `derived_artifact_probes`' own stated "build-free" contract.

### R5 — Fix the argv-length defect unconditionally

Independent of which disposition wins, replace `grep -qxF -- "$added"` with a form that does not pass content as an argv element — feed the needle on stdin (`grep -qxF -f -`), or do the whole containment check in one `awk`/`python3` pass over both blobs. Measured limit: 131,072 bytes per argv element. This is a correctness fix, not a forgiveness one: it does not change any verdict in the consumer repo today, but it stops a long-line path from being reported as "not intact" for a reason that has nothing to do with its content.

### R6 — Test fixtures

`test-task-landing-verify.sh` already has the right shape (mutation-seam `weaken`/`restore`, `expect_rc`, `expect_out`, proof-disposition assertions via `jq -r '.v4.disposition'`). Add:

- A pinned-anchor fixture: a task commits a file, records a `{commit, path, content_sha256}` manifest under its `specs/` dir, a later commit replaces the file wholesale → passes, disposition `pinned_anchor`; plus a negative twin where the recorded hash is wrong → still refuses 12.
- A regenerated-artifact fixture: a single-line JSON file whose one line exceeds 131,072 bytes, diverged by a later commit touching only declared `generated_paths`, with every leaf pointer preserved → passes; twins where (i) the declaration is absent and (ii) a leaf pointer is dropped → both refuse 12.
- Keep the existing `core: hand edit` negative case unchanged as the detection regression guard.

In `test-lean-challenge-snapshot.sh`, cases **M1** (line 617) and **M3** (line 650) hardcode `git show "${sha}:Challenge.lean"`. Change both to read `challenge_path` from the manifest — which is a better test regardless, since it asserts the manifest is self-describing. Add a case asserting two different task numbers produce two different slots and that neither commit changes the other's file.

## Decisions

- **D1. The two causes need two different V4 answers.** No one of the three listed candidates covers both. (b) covers `Challenge.lean` and cannot reach the certificate, which has no pin. (c) covers the certificate and would, if applied to `Challenge.lean`, forgive a genuine 88-line content loss on a path-name basis — exactly what the task forbids. Stated here rather than silently reconciled.
- **D2. Fix cause (1) at the writer, not at V4.** The shared path also breaks `--compare`'s Preflight 3 for every task but the newest snapshot-taker (measured). A V4-side-only answer would leave that broken.
- **D3. `Challenge{N}`, defaulted after argument parsing.** Zero changes to the four path-derivation and lakefile sites; deterministic for the one reader that passes no flag.
- **D4. V4's pinned-anchor disposition is keyed on a verified, task-local pin, never on a path name.** The hash is recomputed; an unverifiable pin forgives nothing.
- **D5. The structural rule is leaf-*pointer* presence, not leaf-value equality** — derived from the live corpus, where the regeneration moved exactly one value (`/identity`) while dropping no pointer.
- **D6. Regeneration equality is rejected on measured cost**, not on principle.
- **D7. The argv-length fix lands regardless of disposition**, as a plain correctness repair.

## Risks & Mitigations

- **A redeploy alone does not make task 163 pass.** Part 2 reads a repo-level declaration that `/home/benjamin/Projects/Sapience/lean-agents/.claude-extensions.json` does not carry (`coupled_generated_surfaces` is absent there, as are `derived_artifact_probes` and `uncommittable_paths`). After redeploying the two scripts, **166 passes** (Part 1 alone suffices) but **163 still refuses on the certificate** until a declaration naming `LeanAgentsBook/*/book.cert.json` is added. *Mitigation*: treat that one added key as part of the task's delivery. `.claude-extensions.json` sits at the project root, outside `.claude/**`, so it is a legitimate hand-edit target under the source-store/deploy boundary, and the standard explicitly documents hand-added sibling keys as the intended mechanism. It is a declaration of fact about the repository, not a grant and not an exemption keyed on a path name inside the script — but the task's "Edit targets" line does not currently mention it, and the acceptance criterion as written would otherwise be unmeetable.
- **Promoting `coupled_generated_surfaces` to a landing consumer contradicts its own standard.** `repo-level-declarations.md` states that this key is read at plan-acceptance time by an advisory check with "no blocking behaviour". A third consumer that can decide a landing verdict changes that. *Mitigation*: either amend that paragraph deliberately, or mint a new sibling key (e.g. `generator_owned_paths`) and register it in the Sibling-Key Index. The new-key route keeps the advisory contract intact and is marginally preferable; the reuse route avoids a near-duplicate schema. Either is defensible; the plan should pick one explicitly rather than drift into reuse.
- **Pointer-presence is a weak assertion for a generated artifact.** A regeneration that preserved every pointer while flipping every ruling would be forgiven. This is stated, not papered over: V4 asks whether the task's work is *represented* on the branch, not whether it is *correct*; a wrong regeneration is a regression, which is a different gate's question. The declaration requirement bounds the blast radius to paths a repository has explicitly said a generator owns.
- **R2 is a blocking prerequisite, not a follow-up.** Landing R1 without R2 converts one refusal into four exit-71 `--check` failures (163, 167, 168, 169 share bare names). The two must land together, and the fixture asserting two co-resident slots do not collide is the guard.
- **The idempotence no-op is masking the true blast radius.** Six of the eight snapshot-taking tasks pass only because a proof already exists at their end commit. Any future re-verification of those tasks after their proof is invalidated would surface the same refusal. The fix is correct for them too, but the consumer repo's current green status understates how many tasks the shared path affects.
- **Manifests recorded before the change keep `challenge_module: "Challenge"`.** `--check` and `lean-plan-compliance-check.sh` keep working (both read the manifest and the pinned commit, which still retrieves — verified). Only `--compare`'s Preflight 3 stays broken for those old manifests, which is no worse than today and is not something a writer change can retroactively repair.

## Context Extension Recommendations

None. This is a `meta` task; the two surfaces that need updating (`challenge-snapshot.md`'s storage and manifest-schema sections, `repo-level-declarations.md`'s `coupled_generated_surfaces` asymmetry paragraph and Sibling-Key Index) are existing hand-authored records named under Generated/Derived Companion Surfaces above, not gaps in context coverage.

## Appendix

**Commands run against the consumer repository** (read-only; no ref, file or record was changed):

- `bash .claude/scripts/task-landing-verify.sh {163,166,164,167,168,169,170,180} --session … --check`
- `git log --oneline --all -- Challenge.lean`; `git log --oneline -8 -- LeanAgentsBook/Execution/book.cert.json`
- `git show --name-only --format= b058cdc8` (17 paths, all `LeanAgentsBook/*/book.cert.json`)
- `git show <manifest.commit>:<challenge_path> | sha256sum` vs `jq -r .content_sha256`, for 163 and 166, at both the pinned commit and the tip
- Net-added-line survival for task 166's `Challenge.lean` (`115eb4ee^`..`115eb4ee` vs tip): 0 of 88
- JSON leaf-pointer/value diff of `LeanAgentsBook/Execution/book.cert.json` between `9a660a19` and `HEAD`, run under `python3 -I`

**Argv-length bisection** (this machine): `grep -qxF -- "$s" <<<"$s"` for `${#s}` ∈ {100000, 131000} succeeds; ∈ {131072, 131073, 200000} fails with *Argument list too long*. `getconf ARG_MAX` = 2097152, confirming the binding limit is the per-argument `MAX_ARG_STRLEN` (128 KiB), not the total.

**Search patterns used for the reader enumeration** (two differently-shaped patterns, per the enumeration-completeness obligation): `grep -rln "challenge/manifest.json" agent-system/` and `grep -rln "challenge_path\|challenge_module\|challenge-module" agent-system/`. Both returned the same four script/agent files; `lean-challenge-observe.sh` appears in neither (it invokes the snapshot script by basename and names no field) and was located through its own invocation site.

**Key source locations**:
- `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh:129` (module default), `:161-166` (task-number validation), `:204` (manifest path), `:330-348` (`do_check` manifest read), `:438-446` (`--check` working-tree exclusion), `:984` (compile scratch path), `:1148` (`CHALLENGE_REL_PATH`), `:1157` (commit subject)
- `agent-system/extensions/core/scripts/task-landing-verify.sh:58-68` (V4 contract prose), `:175-180` (guarded lib-source pattern), `:187` (`EMPTY_TREE`), `:425-442` (`v4_path_intact`), `:443-464` (V4 decision block)
- `agent-system/extensions/lean/scripts/lean-challenge-observe.sh:92-103` (both invocation sites, neither passing `--challenge-module`)
- `agent-system/extensions/lean/scripts/lean-plan-compliance-check.sh:317-326` (manifest join)
- `agent-system/extensions/lean/agents/lean-implementation-agent.md:445-510` (Preflight 2-4)
- `agent-system/extensions/lean/scripts/lean-comparator-run.sh:300-311` (`lakefile_declares_lib`), `:367-384` (lakefile synthesis)
