/**
 * WezTerm integration plugin for opencode
 *
 * This file carries TWO export shapes so one file satisfies two different
 * opencode plugin loaders:
 *
 * - `export const WeztermHooksPlugin = async ({ $, directory }) => {...}` is
 *   the v1 factory-function shape. Any v1.x loader (reading the module's
 *   named export, or `default.server`) runs the FULL feature set below,
 *   including the task number/action display and status-clear behavior.
 * - `export default { id, setup, server }` is the v2 `Module` shape
 *   (`{id, setup}` branch). A v2 loader runs only `setup`, which reproduces
 *   the TTS / amber-tab half of the behavior below. `server` on the same
 *   default object is the v1.4.0 `PluginModule.server` field, kept so a v1
 *   loader reading the default export (instead of the named export) also
 *   gets the full v1 behavior; a v2 loader ignores `server` as an excess
 *   property.
 *
 * Deliberately NOT ported to the v2 `setup` path: task number/action display
 * and status-clear on command submission. v2 exposes no plugin-visible hook
 * that carries a slash command's literal name and arguments before
 * execution (v1's `command.execute.before` has no v2 counterpart), so there
 * is no mechanism to reproduce this half faithfully. This is a deliberate,
 * owner-approved omission, not an oversight — the task number/clear-status
 * behavior remains available only through the v1 export path.
 *
 * v1-only feature set (full, via the named/`server` export):
 * - TTS notification when opencode finishes (session.idle)
 * - TTS notification when opencode needs input (permission.asked, question.asked)
 * - WezTerm amber tab indicator when opencode is waiting (session.idle)
 * - WezTerm task number/action display when workflow commands run (command.execute.before)
 * - WezTerm status clear when user responds (command.execute.before)
 *
 * v2 `setup` feature set (TTS / amber-tab only):
 * - TTS notification when opencode finishes (session.idle)
 * - TTS notification when opencode needs input (permission.asked, form.created)
 * - WezTerm amber tab indicator when opencode is waiting (session.idle)
 *
 * Hook mapping (opencode event -> Claude Code equivalent):
 *   session.idle          -> Stop
 *   permission.asked      -> Notification/permission_prompt
 *   question.asked (v1) / form.created (v2) -> Notification/elicitation_dialog
 *   command.execute.before (v1 only) -> UserPromptSubmit (for task number detection)
 *
 * NOTE: .opencode/settings.json hooks (Stop, UserPromptSubmit, Notification,
 * SessionStart) are Claude Code format and are ignored by opencode. This plugin
 * is the opencode equivalent.
 *
 * TTS Debounce Strategy (trailing-edge), shared by both export paths:
 * - session.idle: Delay TTS by 1.5s (trailing-edge). If session becomes busy
 *   before timer fires, cancel the pending TTS. This prevents premature
 *   announcements when sub-agents complete mid-operation.
 * - permission.asked/question.asked (v1) or form.created (v2): Fire
 *   immediately (no delay) since these require user input and should not be
 *   delayed.
 */
export const WeztermHooksPlugin = async ({ $, directory }) => {
  const hookDir = `${directory}/.opencode/hooks`;

  // Trailing-edge debounce for TTS: delay firing until session stays idle
  // for the configured delay. Cancel pending timer if session becomes busy.
  let pendingTtsTimer = null;
  const TTS_TRAILING_DELAY_MS = parseInt(process.env.TTS_TRAILING_DELAY || "1500", 10);

  return {
    event: async ({ event }) => {
      if (event.type === "session.idle") {
        // Clear any existing pending timer before starting a new one
        if (pendingTtsTimer) {
          clearTimeout(pendingTtsTimer);
          pendingTtsTimer = null;
        }

        // Start trailing-edge timer: TTS fires only if idle persists
        pendingTtsTimer = setTimeout(async () => {
          pendingTtsTimer = null;
          // Opencode finished responding - TTS + wezterm amber tab
          await $`bash ${hookDir}/tts-notify.sh`.cwd(directory).quiet().nothrow();
          await $`bash ${hookDir}/wezterm-notify.sh`.cwd(directory).quiet().nothrow();
        }, TTS_TRAILING_DELAY_MS);
      } else if (event.type === "session.status") {
        // Session became busy (non-idle) - cancel pending TTS
        if (pendingTtsTimer && event.status?.type !== "idle") {
          clearTimeout(pendingTtsTimer);
          pendingTtsTimer = null;
        }
      } else if (
        event.type === "permission.asked" ||
        event.type === "question.asked"
      ) {
        // Opencode needs input or is asking a question - TTS immediately (no delay)
        // Clear any pending idle timer to avoid double-notification
        if (pendingTtsTimer) {
          clearTimeout(pendingTtsTimer);
          pendingTtsTimer = null;
        }
        await $`bash ${hookDir}/tts-notify.sh`.cwd(directory).quiet().nothrow();
      }
    },

    // Fires before a slash command executes - gives command name and arguments
    "command.execute.before": async (input, _output) => {
      const { command, arguments: args } = input;

      // Reconstruct prompt format expected by wezterm-task-number.sh
      // The script reads stdin JSON with a .prompt field matching /research N etc.
      const fakePrompt = `/${command} ${args ?? ""}`;
      const hookInput = JSON.stringify({ prompt: fakePrompt });

      await $`echo ${hookInput} | bash ${hookDir}/wezterm-task-number.sh`
        .cwd(directory).quiet().nothrow();

      // Clear the wezterm amber status since user submitted a new command
      await $`bash ${hookDir}/wezterm-clear-task-number.sh`
        .cwd(directory).quiet().nothrow();
    },
  };
};
