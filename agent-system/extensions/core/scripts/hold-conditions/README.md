# hold-conditions/ — the `command_exits_zero` allowlist root

This directory is the ONLY place a `hold_until` route verdict's `command_exits_zero` condition
kind can ever execute code from. `scripts/orchestrate-cycle-plan.sh`'s
`evaluate_hold_until_conditions()` resolves a held task's `condition.command` value against this
directory and this directory alone; nothing outside it is reachable from that condition kind,
regardless of what string a proposing plan-round agent writes.

## The contract a script placed here must meet

- **No-argument, exit-code-only.** A script here is invoked as `timeout 10 bash "$resolved"` —
  one argv entry, no arguments, no shell interpolation of any agent-supplied text anywhere on the
  invocation path. The script's own exit code is the condition's answer: exit 0 means the
  condition is met; any non-zero exit (including a timeout) means it is not met yet.
- **Operator-authored, not agent-authored.** A script here is added by a human maintaining this
  repository, reviewed like any other script in this tree. A plan-round agent's `hold_until`
  verdict selects a script BY NAME from this fixed set — it never supplies code, and it never
  causes a new file to be written here.
- **Bounded.** The evaluator applies a 10-second `timeout`. A script that legitimately needs
  longer to answer "is the condition met" should write its own fast, cheap check here (e.g. a
  file/lock probe) rather than performing the full underlying work inline.
- **Idempotent and side-effect-free.** The evaluator may invoke a script here at most once per
  cycle per held task, but a held task can span many cycles across many `/orchestrate`
  invocations, so a script here may run many times over a hold's lifetime. It must only ever
  REPORT whether a condition holds, never cause it to become true.

## How a value resolves (and how it fails safely)

Given a `condition.command` value `V`:

1. `V` must match `^[A-Za-z0-9_.-]+$` — a bare basename only. No `/`, so no path traversal is
   expressible at all; `..`, an absolute path, or any directory component is rejected on this
   pattern alone.
2. The candidate path `hold-conditions/V` is resolved via `realpath`, and the canonicalized
   result must be a regular, readable file whose PARENT directory is exactly this allowlist
   root — not a symlink pointing outside it, not a file one directory up or down.
3. Only once both checks pass is the script invoked, exactly as described above.

A value failing either check does **not** execute and does **not** clear the hold. It degrades
to `human_only` handling instead — the same surfacing path a condition kind that is genuinely
non-machine-checkable takes — naming the rejected value in the resulting Needs Attention row, so
the failure is loud rather than silently swallowed. See
`context/patterns/hold-until-evaluation.md` for the full evaluator contract this directory is
one half of, and `context/contracts/route-verdict.md`'s hold_until Condition Vocabulary for the
five closed condition kinds `command_exits_zero` is one member of.

## Adding a new condition script

1. Write the script here, as a plain executable or plain `bash` file — no shebang requirement
   beyond what `bash "$resolved"` itself needs, since it is always invoked via an explicit `bash`
   call rather than relying on the execute bit.
2. Keep it fast (well under the 10-second timeout) and dependency-free where practical.
3. Name it descriptively — the name IS the public, agent-selectable identifier a `hold_until`
   verdict's `condition.command` field will carry.
4. Document, in a header comment inside the script itself, exactly what condition it reports and
   what exit 0 means for that specific check.
