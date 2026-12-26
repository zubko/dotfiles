local quotes = require("agent_fork.quote")

local M = {}

local terminal = "com.superlogical.terminal"
-- Claude Code and Codex both draw a two-column prompt before the input text.
local input_column = 3
local agents = { ["claude-code"] = true, codex = true }

local function screen(ctx, args)
  local result = rex.block.call(terminal, "format", { block_id = ctx.block_id, format = args.format, extra_cursor = args.extra_cursor })
  return result and result.content or ""
end

local function find_agent(ctx)
  local status = rex.block.call(terminal, "program_status", { block_id = ctx.block_id })
  for _, record in ipairs(status and status.records or {}) do
    if agents[record.app] then return record.app end
  end
end

local function is_inside_line(ctx)
  local column = screen(ctx, { format = "vt", extra_cursor = true }):match("\27%[%d+;(%d+)H[^H]*$")
  return column ~= nil and tonumber(column) > input_column
end

local function paste(ctx, text)
  local sent, err = rex.call("block.event", {
    session_id = ctx.session_id,
    block_id = ctx.block_id,
    event = { type = "paste", payload = { text = text } },
  })
  if not sent then error("Paste as quote: " .. tostring(err), 0) end
end

function M.paste(ctx)
  local clipboard, err = rex.exec({ "/usr/bin/pbpaste" }, { env = { LC_ALL = "en_US.UTF-8" }, timeout = 2 })
  if not clipboard then error("Paste as quote: " .. tostring(err), 0) end
  if not clipboard.stdout:find("[^%s%c]") then return end

  local agent = find_agent(ctx)
  if not agent then return paste(ctx, clipboard.stdout) end

  local text = quotes.quote(clipboard.stdout)
  if is_inside_line(ctx) then text = "\n" .. text end
  if agent ~= "claude-code" then return paste(ctx, text) end

  -- The cursor is after the last line, so that line is visible even when a long quote scrolls.
  local last_line = text:match(".*(> [^\n]*)"):sub(1, 20)
  local before = screen(ctx, {})
  paste(ctx, text)
  for _ = 1, 8 do
    rex.exec({ "/bin/sleep", "0.05" })
    local after = screen(ctx, {})
    if quotes.count_collapsed(after) > quotes.count_collapsed(before) then return paste(ctx, text) end
    if quotes.count(after, last_line) > quotes.count(before, last_line) then return end
  end
end

function M.key(ctx)
  M.paste(ctx)
  return true
end

rex.action{
  name = "paste_as_quote",
  title = "Paste as Quote",
  description = "Paste the clipboard into the Claude Code or Codex input as a Markdown quote.",
  category = "Pane",
  keywords = "claude codex clipboard quote markdown",
  run = M.paste,
}

return M
