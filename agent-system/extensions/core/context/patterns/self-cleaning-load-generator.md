# Self-Cleaning Load Generator

## Scope

Any command that creates synthetic CPU, memory or I/O load in order to measure something under
contention: reproducing a load-dependent test flake, calibrating a timeout ceiling, probing a
scheduler gap. Mechanically enforced by `hooks/validate-load-generator.sh`, a PreToolUse hook on
the `Bash` matcher.

Not in scope: real workloads (a build, a test suite, a benchmark that does useful work). Those
terminate on their own. A spinner exists only to waste cycles and has no natural end, which is the
whole difficulty.

## The Rule

A synthetic load generator MUST clean up on every exit path. `trap cleanup EXIT INT TERM`, in a
script that runs in the FOREGROUND for the whole measurement window, is the only construct that
achieves this.

```bash
#!/usr/bin/env bash
# hog-probe.sh <N_HOGS> <SETTLE_SECONDS>
set -uo pipefail
N="${1:?N_HOGS required}"
SETTLE="${2:-45}"

PIDS=()
cleanup() {
  for pid in "${PIDS[@]:-}"; do
    kill "$pid" >/dev/null 2>&1 || true
  done
}
trap cleanup EXIT INT TERM

for ((i = 0; i < N; i++)); do
  ( while true; do :; done ) &
  PIDS+=("$!")
done
echo "started $N hogs: ${PIDS[*]}" >&2

sleep "$SETTLE"
echo "load after ${SETTLE}s settle: $(cat /proc/loadavg)" >&2

<run the measurement here>
```

Invoke it as a plain foreground call — `bash hog-probe.sh 4 45` — and size `N` well below the
core count (`nproc`), leaving headroom for the measurement itself and for whatever else shares the
host.

## Why Each Weaker Form Fails

**Inline `kill` after the measurement.** Tracking PIDs and killing them on the last line looks
equivalent to a trap and is not: it runs only on the success path. A firing `timeout`, a Ctrl-C, a
cancelled dispatch, or any upstream non-zero exit skips it and leaks every hog. The trap covers
all four; nothing else does.

**`run_in_background: true`.** This cannot be made safe, and a trap does not rescue it. The
wrapper shell exits as soon as its own last statement returns, so either the trap fires
immediately and kills the hogs before they load anything, or — with no trap — every child is
reparented to pid 1 and spins until an operator kills it by hand. There is no third outcome. Load
meant to persist across a measurement window must come from a foreground script that stays alive
for that window.

**A bare `&` loop with no bookkeeping.** `for i in $(seq 1 22); do node -e "while(true){}" & done`
keeps no PIDs, so nothing can be killed afterwards even deliberately; `jobs -p` is lost with the
shell. This is the shape that actually leaked.

## The Second Cost

The CPU is the cheap half. A leaked hog is measured as ambient load by every other probe on the
host, so it silently corrupts concurrent work — and under `/orchestrate`, sibling dispatches on
the same workstation are the normal case, not the exception. One such leak drove host load past 30
on a 24-core box while a sibling dispatch was calibrating a load ceiling; the sibling filed an
`unexpected-concurrent-activity` issue naming the foreign PIDs and had one of its readings
confounded. Treat a load generator as a shared-territory mutation, not a private one.

Before concluding that a load-dependent effect is real, check the host for foreign load you did
not create:

```bash
cat /proc/loadavg
ps -eo pid,ppid,%cpu,etime,args --sort=-%cpu --no-headers | head -20
```

A high-CPU process whose PPID is 1 (or a `systemd --user` pid) is an orphan: somebody's leak, and
never part of the phenomenon under study.

## Before You Generate Load At All

Synthetic load is the second thing to try. Reproduce under organic load first: it costs nothing,
it cannot leak, and when it works the synthetic probe was never needed. In the incident above the
flake reproduced directly under the host's own ambient load, and the hogs that leaked turned out
to be unnecessary to the finding they were started for.

If the host already carries enough load — a concurrent build, a parallel test split — measure
against that and record what else was running.

## Enforcement

`hooks/validate-load-generator.sh` blocks, with exit code 2 and a stderr remedy, a Bash command
that backgrounds a spin construct and either sets `run_in_background: true` or carries no `trap`.
It recognizes inline-interpreter infinite loops (`while(true)`, `for(;;)`, `while True:`), shell
infinite loops with a `:`/`true` body, and the canonical shell hogs (`yes >`, `dd if=/dev/zero`,
`shaNsum /dev/zero`). It does not match `stress`/`stress-ng`, whose `--timeout` is already a
cleanup guarantee.

It fails open — exit 0, never a crash — when `jq` is missing, stdin is empty or unparseable,
`tool_input.command` is absent, or the command contains any heredoc-like construct. The heredoc
bail-out is deliberate: a heredoc body that merely describes a spinner (documentation, a test
fixture, this file) must never be blocked, and the hook declines to guess. Author such documents
with the Write or Edit tool, where no `Bash` matcher applies.

A spinner launched from an already-written script file carries no spinner tokens in the Bash
command string and is therefore never seen by the hook. That is the intended escape hatch, and it
is exactly where the trap belongs.
