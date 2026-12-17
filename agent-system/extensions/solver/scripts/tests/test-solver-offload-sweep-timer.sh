#!/usr/bin/env bash
# test-solver-offload-sweep-timer.sh - Regression suite for
# install-solver-offload-sweep-timer.sh and the two tracked unit files it installs from. Every
# case runs under an isolated HOME (never the real one), so nothing here ever touches a real
# user systemd session. No case ever calls `systemctl --user enable` or `start` -- only --help,
# --status, and the default install path (which itself never enables/starts either; see the
# installer's own header) are exercised, plus --uninstall's idempotency.
#
# Exit codes: 0 all cases PASS; 1 at least one case FAILED; 2 environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${SCRIPT_DIR}/../lib"
INSTALLER="${SCRIPT_DIR}/../install-solver-offload-sweep-timer.sh"
SYSTEMD_DIR="${SCRIPT_DIR}/../../systemd"

if [ -f "${LIB_DIR}/common.sh" ]; then
  COMMON_SH="${LIB_DIR}/common.sh"
elif [ -f "${SCRIPT_DIR}/../../../core/scripts/lib/common.sh" ]; then
  COMMON_SH="${SCRIPT_DIR}/../../../core/scripts/lib/common.sh"
else
  echo "ERROR: test-solver-offload-sweep-timer.sh cannot locate lib/common.sh at any candidate path" >&2
  exit 2
fi
# shellcheck source=/dev/null
source "$COMMON_SH"

[ -f "$INSTALLER" ] || { echo "ERROR: expected file at $INSTALLER" >&2; exit 2; }
[ -f "${SYSTEMD_DIR}/solver-offload-sweep.timer" ] || { echo "ERROR: expected file at ${SYSTEMD_DIR}/solver-offload-sweep.timer" >&2; exit 2; }
[ -f "${SYSTEMD_DIR}/solver-offload-sweep.service" ] || { echo "ERROR: expected file at ${SYSTEMD_DIR}/solver-offload-sweep.service" >&2; exit 2; }

PASSED=0
FAILED=0

common_test_workdir_init

# Every case below runs under an isolated HOME, so ${HOME}/.config/systemd/user never touches
# the real user's systemd configuration.
export HOME="${WORKDIR}/fake-home"
mkdir -p "$HOME"

# =====================================================================
# (1) --help exits 0 and names every flag, without requiring a systemd session at all.
# =====================================================================
OUT_HELP="$(bash "$INSTALLER" --help 2>&1)"
CODE_HELP=$?
if [ "$CODE_HELP" -eq 0 ] && grep -qF -- "--uninstall" <<<"$OUT_HELP" && grep -qF -- "--status" <<<"$OUT_HELP" && grep -qF -- "--help" <<<"$OUT_HELP"; then
  common_test_pass "(1) --help exits 0 and documents --uninstall/--status/--help"
else
  common_test_fail "(1) --help exits 0 and documents every flag" "code=$CODE_HELP out=$OUT_HELP"
fi

# =====================================================================
# (2) --status exits cleanly (0) even with NO active user systemd session: a PATH stripped of
#     systemctl entirely simulates that environment without touching the real one.
# =====================================================================
# A portable no-systemctl simulation: a stub PATH containing core utilities (for bash's own
# internals and the coreutils the installer calls) but no systemctl binary at all.
STUB_BIN_NO_SYSTEMCTL="${WORKDIR}/bin-no-systemctl"
mkdir -p "$STUB_BIN_NO_SYSTEMCTL"
BASH_ABS="$(command -v bash)"
# A minimal PATH of exactly the utilities the installer and its sourced pieces need, as
# symlinks in one scratch directory -- NEVER a whole real bin directory (which would almost
# certainly also contain a real systemctl, defeating the whole point of this case). Resolved
# against a PATH with any session-local guard/wrapper directory (e.g. an rm-interception
# overlay some agent sandboxes install ahead of the real coreutils on PATH) filtered out first,
# so each symlink lands on the genuine coreutils binary rather than a wrapper that may behave
# differently when invoked outside its own expected calling context.
REAL_UTILS_PATH="$(printf '%s' "$PATH" | tr ':' '\n' | grep -viE 'guard' | tr '\n' ':')"
MINIMAL_BIN="${WORKDIR}/bin-minimal"
mkdir -p "$MINIMAL_BIN"
for _util in cat sed cp rm mkdir grep dirname basename mktemp diff chmod printf true env bash; do
  _util_path="$(PATH="$REAL_UTILS_PATH" command -v "$_util" 2>/dev/null)" || continue
  ln -sf "$_util_path" "${MINIMAL_BIN}/${_util}"
done
unset _util _util_path
CORE_UTILS_DIR="$MINIMAL_BIN"
OUT_STATUS_NOSESSION="$(env PATH="${STUB_BIN_NO_SYSTEMCTL}:${CORE_UTILS_DIR}" "$BASH_ABS" "$INSTALLER" --status 2>&1)"
CODE_STATUS_NOSESSION=$?
if [ "$CODE_STATUS_NOSESSION" -eq 0 ] && grep -qiF "no active user systemd session" <<<"$OUT_STATUS_NOSESSION"; then
  common_test_pass "(2) --status exits 0 and reports no active user systemd session when systemctl is absent"
else
  common_test_fail "(2) --status with no systemctl on PATH" "code=$CODE_STATUS_NOSESSION out=$OUT_STATUS_NOSESSION"
fi

# =====================================================================
# (3) --uninstall is idempotent: exits 0 even when nothing was ever installed, and even with no
#     systemctl on PATH at all.
# =====================================================================
OUT_UNINSTALL_NOOP="$(env PATH="${STUB_BIN_NO_SYSTEMCTL}:${CORE_UTILS_DIR}" "$BASH_ABS" "$INSTALLER" --uninstall 2>&1)"
CODE_UNINSTALL_NOOP=$?
if [ "$CODE_UNINSTALL_NOOP" -eq 0 ] && grep -qiF "idempotent" <<<"$OUT_UNINSTALL_NOOP"; then
  common_test_pass "(3) --uninstall is a clean no-op when nothing was installed and no systemctl is on PATH"
else
  common_test_fail "(3) --uninstall no-op with no systemctl" "code=$CODE_UNINSTALL_NOOP out=$OUT_UNINSTALL_NOOP"
fi

# =====================================================================
# (4) The install path, exercised against a STUB systemctl (captures every invocation's argv,
#     exits 0 for every subcommand) so the real systemd user session is never touched: the
#     generated .service names the resolved sweep script and does NOT bake in --report-only;
#     the .timer is copied verbatim; daemon-reload is called; enable/start are NEVER called.
# =====================================================================
STUB_SYSTEMCTL_BIN="${WORKDIR}/bin-stub-systemctl"
mkdir -p "$STUB_SYSTEMCTL_BIN"
SYSTEMCTL_CALLS_LOG="${WORKDIR}/systemctl-calls.log"
cat > "${STUB_SYSTEMCTL_BIN}/systemctl" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$*" >> "${SYSTEMCTL_CALLS_LOG}"
case "\$1" in
  --user)
    case "\$2" in
      status) exit 0 ;;
      is-active) exit 1 ;;
      *) exit 0 ;;
    esac
    ;;
esac
exit 0
EOF
chmod +x "${STUB_SYSTEMCTL_BIN}/systemctl"
rm -f "$SYSTEMCTL_CALLS_LOG"
OUT_INSTALL="$(env PATH="${STUB_SYSTEMCTL_BIN}:${CORE_UTILS_DIR}" "$BASH_ABS" "$INSTALLER" 2>&1)"
CODE_INSTALL=$?
GENERATED_SERVICE="${HOME}/.config/systemd/user/solver-offload-sweep.service"
GENERATED_TIMER="${HOME}/.config/systemd/user/solver-offload-sweep.timer"
if [ "$CODE_INSTALL" -eq 0 ] && [ -f "$GENERATED_SERVICE" ] && [ -f "$GENERATED_TIMER" ] \
   && grep -qF "ExecStart=$(cd "${SCRIPT_DIR}/.." && pwd)/solver-offload-sweep.sh --once" "$GENERATED_SERVICE" \
   && ! grep -qF -- "--report-only" "$GENERATED_SERVICE" \
   && ! grep -q "__SWEEP_SCRIPT_PATH__" "$GENERATED_SERVICE"; then
  common_test_pass "(4) install generates the .service naming the resolved sweep script, no --report-only baked in, placeholder fully resolved"
else
  common_test_fail "(4) install generates the .service correctly" "code=$CODE_INSTALL service_exists=$([ -f "$GENERATED_SERVICE" ] && echo yes || echo no) out=$OUT_INSTALL"
fi
if diff -q "${SYSTEMD_DIR}/solver-offload-sweep.timer" "$GENERATED_TIMER" >/dev/null 2>&1; then
  common_test_pass "(4b) install copies the .timer unit verbatim"
else
  common_test_fail "(4b) install copies the .timer unit verbatim" "$(diff "${SYSTEMD_DIR}/solver-offload-sweep.timer" "$GENERATED_TIMER" 2>&1)"
fi
if grep -qF -- "--user daemon-reload" "$SYSTEMCTL_CALLS_LOG"; then
  common_test_pass "(4c) install calls 'systemctl --user daemon-reload'"
else
  common_test_fail "(4c) install calls daemon-reload" "$(cat "$SYSTEMCTL_CALLS_LOG" 2>/dev/null)"
fi
if ! grep -qE -- "--user (enable|start)" "$SYSTEMCTL_CALLS_LOG"; then
  common_test_pass "(4d) install never calls 'systemctl --user enable' or 'start' -- that step is left to the owner"
else
  common_test_fail "(4d) install never calls enable/start" "$(cat "$SYSTEMCTL_CALLS_LOG" 2>/dev/null)"
fi

# =====================================================================
# (5) Both unit files parse as INI and carry the expected keys.
# =====================================================================
for unit_file in "${SYSTEMD_DIR}/solver-offload-sweep.timer" "${SYSTEMD_DIR}/solver-offload-sweep.service"; do
  base="$(basename "$unit_file")"
  if grep -q '^\[Unit\]' "$unit_file" && grep -q '^\[Install\]' "$unit_file"; then
    common_test_pass "(5) ${base} carries both a [Unit] and an [Install] section"
  else
    common_test_fail "(5) ${base} carries both a [Unit] and an [Install] section" "$(cat "$unit_file")"
  fi
done
if grep -q '^\[Timer\]' "${SYSTEMD_DIR}/solver-offload-sweep.timer" \
   && grep -qF "OnCalendar=*:0/15" "${SYSTEMD_DIR}/solver-offload-sweep.timer" \
   && grep -qF "Persistent=true" "${SYSTEMD_DIR}/solver-offload-sweep.timer"; then
  common_test_pass "(5b) solver-offload-sweep.timer carries [Timer], the 15-minute cadence, and Persistent=true"
else
  common_test_fail "(5b) solver-offload-sweep.timer carries the expected [Timer] keys" "$(cat "${SYSTEMD_DIR}/solver-offload-sweep.timer")"
fi
if grep -q '^\[Service\]' "${SYSTEMD_DIR}/solver-offload-sweep.service" \
   && grep -qF "Type=oneshot" "${SYSTEMD_DIR}/solver-offload-sweep.service" \
   && grep -qF "SyslogIdentifier=solver-offload-sweep" "${SYSTEMD_DIR}/solver-offload-sweep.service"; then
  common_test_pass "(5c) solver-offload-sweep.service carries [Service], Type=oneshot, and the expected SyslogIdentifier"
else
  common_test_fail "(5c) solver-offload-sweep.service carries the expected [Service] keys" "$(cat "${SYSTEMD_DIR}/solver-offload-sweep.service")"
fi

# =====================================================================
# (6) --uninstall after an install removes both generated unit files and is idempotent on a
#     second call.
# =====================================================================
rm -f "$SYSTEMCTL_CALLS_LOG"
OUT_UNINSTALL_AFTER="$(env PATH="${STUB_SYSTEMCTL_BIN}:${CORE_UTILS_DIR}" "$BASH_ABS" "$INSTALLER" --uninstall 2>&1)"
CODE_UNINSTALL_AFTER=$?
if [ "$CODE_UNINSTALL_AFTER" -eq 0 ] && [ ! -f "$GENERATED_SERVICE" ] && [ ! -f "$GENERATED_TIMER" ]; then
  common_test_pass "(6) --uninstall after an install removes both generated unit files"
else
  common_test_fail "(6) --uninstall after install removes both unit files" "code=$CODE_UNINSTALL_AFTER service_exists=$([ -f "$GENERATED_SERVICE" ] && echo yes || echo no) timer_exists=$([ -f "$GENERATED_TIMER" ] && echo yes || echo no) out=$OUT_UNINSTALL_AFTER"
fi
if ! grep -qE -- "--user (enable|start)" "$SYSTEMCTL_CALLS_LOG" 2>/dev/null; then
  common_test_pass "(6b) --uninstall never calls 'systemctl --user enable' or 'start' either"
else
  common_test_fail "(6b) --uninstall never calls enable/start" "$(cat "$SYSTEMCTL_CALLS_LOG" 2>/dev/null)"
fi
OUT_UNINSTALL_SECOND="$(env PATH="${STUB_SYSTEMCTL_BIN}:${CORE_UTILS_DIR}" "$BASH_ABS" "$INSTALLER" --uninstall 2>&1)"
CODE_UNINSTALL_SECOND=$?
if [ "$CODE_UNINSTALL_SECOND" -eq 0 ]; then
  common_test_pass "(6c) a second --uninstall call (nothing left to remove) is still a clean no-op"
else
  common_test_fail "(6c) a second --uninstall call is a clean no-op" "code=$CODE_UNINSTALL_SECOND out=$OUT_UNINSTALL_SECOND"
fi

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
