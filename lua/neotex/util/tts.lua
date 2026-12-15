-- Text-to-Speech (TTS) playback via Piper
--
-- Reads the current buffer aloud from the cursor position through end-of-buffer using
-- Piper (offline neural TTS) piped into a system audio player. Provides a single toggle:
-- press to start reading from the cursor, press again to stop immediately.
--
-- Requirements:
--   - piper (offline TTS engine)
--   - a voice model (.onnx) with a matching .onnx.json sidecar (for sample rate)
--   - play (sox) or pw-play (PipeWire) for audio playback
--
-- Usage:
--   <leader>vl - Toggle reading the buffer aloud from the cursor (which-key)
--
-- Configuration (optional):
--   vim.g.tts_model_path = "~/.local/share/piper/en_US-lessac-medium.onnx"

local M = {}

-- Module state
local job_id = nil -- nil == not playing
local cleanup_registered = false

-- Configuration
local DEFAULT_SAMPLE_RATE = 22050
local DEFAULT_MODEL_PATH = vim.fn.expand("~/.local/share/piper/en_US-lessac-medium.onnx")

local function get_model_path()
  return vim.g.tts_model_path and vim.fn.expand(vim.g.tts_model_path) or DEFAULT_MODEL_PATH
end

local function notify(msg, level)
  level = level or vim.log.levels.INFO
  vim.notify("[TTS] " .. msg, level)
end

local function command_exists(cmd)
  return vim.fn.executable(cmd) == 1
end

--- Read the sample rate from a Piper voice model's `.onnx.json` sidecar.
---
--- Falls back to DEFAULT_SAMPLE_RATE (22050) when the sidecar is missing or unparseable.
---
--- @param model_path string Absolute path to the `.onnx` voice model
--- @return number sample_rate Sample rate in Hz
local function get_sample_rate(model_path)
  local ok_read, lines = pcall(vim.fn.readfile, model_path .. ".json")
  if not ok_read or not lines then
    return DEFAULT_SAMPLE_RATE
  end

  local ok_decode, decoded = pcall(vim.fn.json_decode, table.concat(lines, "\n"))
  if not ok_decode or type(decoded) ~= "table" then
    return DEFAULT_SAMPLE_RATE
  end

  local audio = decoded.audio
  if type(audio) == "table" and type(audio.sample_rate) == "number" then
    return audio.sample_rate
  end

  return DEFAULT_SAMPLE_RATE
end

--- Extract buffer text from the cursor position through end-of-buffer.
---
--- The first line is column-sliced so reading starts at the exact cursor column, not
--- merely the cursor line.
---
--- @return string text Newline-joined text from cursor to end of buffer
local function get_text()
  local cursor = vim.api.nvim_win_get_cursor(0)
  local row, col = cursor[1], cursor[2]

  local first_line = vim.api.nvim_buf_get_lines(0, row - 1, row, false)[1] or ""
  local lines = { first_line:sub(col + 1) }

  local rest = vim.api.nvim_buf_get_lines(0, row, -1, false)
  vim.list_extend(lines, rest)

  return table.concat(lines, "\n")
end

--- Resolve the audio player invocation for the given sample rate.
---
--- Prefers `play` (sox); falls back to `pw-play` (PipeWire) if `play` is unavailable.
---
--- @param sample_rate number Sample rate in Hz to configure the player for
--- @return string|nil player_cmd Shell command fragment for the resolved player, or nil
--- if no supported player is installed
local function resolve_player(sample_rate)
  if command_exists("play") then
    return string.format("play -q -t raw -r %d -e signed -b 16 -c 1 -", sample_rate)
  elseif command_exists("pw-play") then
    return string.format("pw-play --raw --rate=%d --format=s16 --channels=1 -", sample_rate)
  end
  return nil
end

--- Check whether audio is currently playing.
---
--- @return boolean playing True if a playback job is active
function M.is_playing()
  return job_id ~= nil
end

--- Run TTS dependency diagnostics.
---
--- Checks for `piper`, an audio player (`play`/`pw-play`), the configured voice model, and
--- its `.onnx.json` sidecar. Reports each finding via `notify`.
---
--- @return boolean ok True if all required dependencies are satisfied
function M.health()
  local model_path = get_model_path()
  local issues = {}

  if not command_exists("piper") then
    table.insert(issues, "piper not found on PATH")
  end

  if not (command_exists("play") or command_exists("pw-play")) then
    table.insert(issues, "no audio player found (install sox for `play` or use PipeWire `pw-play`)")
  end

  if vim.fn.filereadable(model_path) ~= 1 then
    table.insert(issues, "voice model not found at " .. model_path)
  elseif vim.fn.filereadable(model_path .. ".json") ~= 1 then
    table.insert(issues, "voice model sidecar not found at " .. model_path .. ".json "
      .. "(falling back to " .. DEFAULT_SAMPLE_RATE .. "Hz)")
  end

  if #issues == 0 then
    notify("All dependencies satisfied!", vim.log.levels.INFO)
    return true
  else
    for _, issue in ipairs(issues) do
      notify("Issue: " .. issue, vim.log.levels.ERROR)
    end
    return false
  end
end

--- Register lazy `VimLeavePre` cleanup (idempotent; guarded by `cleanup_registered`).
---
--- Ensures no orphaned `piper`/`play` processes survive Neovim exit. Registered lazily from
--- `M.start()` rather than an unwired `M.setup()`, avoiding the gap noted in `sleep-inhibit.lua`
--- (whose cleanup augroup is only created if `setup()` happens to be called).
local function ensure_cleanup()
  if cleanup_registered then
    return
  end

  local group = vim.api.nvim_create_augroup("TTSPlayback", { clear = true })
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = group,
    callback = function()
      if M.is_playing() then
        M.stop()
      end
    end,
    desc = "Stop TTS playback on Neovim exit",
  })

  cleanup_registered = true
end

--- Start reading supplied text, or the buffer, aloud.
---
--- No-op (idempotent) if playback is already active. Spawns the `piper | play` pipeline as a
--- single shell job so `M.stop()` can tear down the whole pipeline with one `jobstop`. Text is
--- fed to piper's stdin via `chansend`, then `chanclose(stdin)` signals EOF (piper hangs
--- waiting for input without it).
---
--- @param opts {text: string|nil}|nil opts.text, when given, is spoken instead of reading the
--- current buffer from the cursor; an omitted or nil opts.text preserves today's buffer-read
--- behavior.
function M.start(opts)
  opts = opts or {}

  if M.is_playing() then
    return
  end

  if not command_exists("piper") then
    notify("piper not found on PATH", vim.log.levels.ERROR)
    return
  end

  local model_path = get_model_path()
  if vim.fn.filereadable(model_path) ~= 1 then
    notify("voice model not found at " .. model_path, vim.log.levels.ERROR)
    return
  end

  local sample_rate = get_sample_rate(model_path)
  local player_cmd = resolve_player(sample_rate)
  if not player_cmd then
    notify(
      "no audio player found (install sox for `play` or use PipeWire `pw-play`)",
      vim.log.levels.ERROR
    )
    return
  end

  local text = opts.text or get_text()
  if text:match("^%s*$") then
    notify("Nothing to read", vim.log.levels.WARN)
    return
  end

  local cmd = string.format(
    "piper -m %s --output_raw -q | %s",
    vim.fn.shellescape(model_path),
    player_cmd
  )

  job_id = vim.fn.jobstart({ "sh", "-c", cmd }, {
    on_exit = function(_, _, _)
      job_id = nil
    end,
  })

  if not job_id or job_id <= 0 then
    notify("Failed to start TTS playback", vim.log.levels.ERROR)
    job_id = nil
    return
  end

  ensure_cleanup()
  vim.fn.chansend(job_id, text)
  vim.fn.chanclose(job_id, "stdin")
  notify("Reading buffer...", vim.log.levels.INFO)
end

--- Stop TTS playback immediately.
---
--- No-op if not currently playing. Relies on the `on_exit` callback (registered in
--- `M.start()`) to reset `job_id`; does not clear the state directly here.
function M.stop()
  if not M.is_playing() then
    return
  end

  pcall(vim.fn.jobstop, job_id)
  notify("Stopped", vim.log.levels.INFO)
end

--- Toggle TTS playback: start reading supplied text (or the cursor-forward buffer, when
--- opts.text is omitted) if idle, stop if playing.
---
--- @param opts {text: string|nil}|nil Forwarded to M.start(); see its doc comment.
function M.toggle(opts)
  if M.is_playing() then
    M.stop()
  else
    M.start(opts)
  end
end

return M
