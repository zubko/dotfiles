local M = {}

local terminal = "com.superlogical.terminal"
local home = os.getenv("HOME")
local scripts = (os.getenv("XDG_CONFIG_HOME") or home .. "/.config") .. "/rex/agent_fork"
local state = (os.getenv("XDG_STATE_HOME") or home .. "/.local/state") .. "/rex-agent-fork"
local copy_max_age = 10
-- Rex rejects a tab or session name longer than 128 characters.
local max_name_bytes = 120

-- The Rex server on macOS does not have the rex CLI in its PATH.
local function find_rex()
  local bundled = home .. "/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex"
  local file = io.open(bundled, "r")
  if not file then return "rex" end
  file:close()
  return bundled
end

local rex_bin = find_rex()
M.rex_bin = rex_bin

local fork_args = {
  claude = function(command)
    command[#command + 1] = "--fork-session"
    return command
  end,
  codex = function(command)
    command[1] = "codex"
    for i, arg in ipairs(command) do
      if arg == "resume" then
        command[i] = "fork"
        return command
      end
    end
  end,
}

local function shell_quote(arg)
  if arg:match("^[%w_./:=@%%+-]+$") then return arg end
  return "'" .. arg:gsub("'", "'\\''") .. "'"
end

local function find_agent(ctx)
  local result, err = rex.block.call(terminal, "program_resume_records", { block_id = ctx.block_id })
  if not result then error("Fork agent: " .. tostring(err), 0) end
  for _, record in ipairs(result.records or {}) do
    local to_fork = record.chosen and record.command and fork_args[record.program]
    local command = to_fork and to_fork(record.command)
    if command then
      local words = {}
      for i, arg in ipairs(command) do words[i] = shell_quote(arg) end
      return { command = table.concat(words, " "), cwd = record.cwd }
    end
  end
  error("Fork agent: no Claude Code or Codex conversation in this pane", 0)
end

local function take_recent_copy(block_id)
  local path = state .. "/last-copy"
  local file = io.open(path, "r")
  if not file then return nil end
  local line = file:read("*l") or ""
  file:close()
  local time, block, id = line:match("^(%d+) (%S+) (%d+)$")
  if block ~= block_id or os.time() - tonumber(time) > copy_max_age then return nil end
  os.remove(path)
  return id
end

local splits = {
  left = { direction = "horizontal", side = "before" },
  right = { direction = "horizontal", side = "after" },
  up = { direction = "vertical", side = "before" },
  down = { direction = "vertical", side = "after" },
}

local function cut_name(name)
  if #name <= max_name_bytes then return name end
  return (name:sub(1, max_name_bytes):gsub("[\192-\255][\128-\191]*$", ""))
end

local function tab_name(session_id, window)
  if window.label ~= "Window " .. window.window_id:sub(-8) then return window.label end
  if not window.focused_block_id then return nil end
  local result = rex.call("block.method", {
    session_id = session_id,
    block_id = window.focused_block_id,
    method = "title",
  })
  local title = result and result.title and result.title:gsub("%c", ""):match("^%s*(.-)%s*$")
  return title and title ~= "" and cut_name(title) or nil
end

M.tab_name = tab_name

local function split_number(name)
  local base, number = name:match("^(.*%S)%s+(%d+)$")
  if base then return base, tonumber(number) end
  return name, 1
end

local function has_block(window, block_id)
  for _, layer in ipairs(window.layers or {}) do
    for _, block in ipairs(layer.blocks or {}) do
      if block.block_id == block_id then return true end
    end
  end
  return false
end

local function next_name(current, names)
  local base = split_number(current)
  local biggest = 1
  for _, name in ipairs(names) do
    local other, number = split_number(name)
    if other == base then biggest = math.max(biggest, number) end
  end
  return string.format("%s %d", cut_name(base), biggest + 1)
end

local function tab_names(ctx)
  local view = rex.call("session.view", { session_id = ctx.session_id })
  local names, current = {}, nil
  for _, window in ipairs(view and view.windows or {}) do
    local name = tab_name(ctx.session_id, window)
    if name then
      names[#names + 1] = name
      if has_block(window, ctx.block_id) then current = name end
    end
  end
  return current, names
end

local function next_session_name(ctx)
  local list = rex.call("session.list", {})
  local names, current = {}, nil
  for _, session in ipairs(list and list.sessions or {}) do
    names[#names + 1] = session.label
    if session.session_id == ctx.session_id then current = session.label end
  end
  return current and next_name(current, names)
end

local function open_pane(ctx, layout, to)
  if to == "session" then
    local created, err = rex.call("session.create", {
      label = next_session_name(ctx),
      initial_windows = { { window_label = tab_names(ctx), layout = layout } },
    })
    if not created then return nil, err end
    local window = created.initial_windows[1]
    return { session_id = created.session_id, window_id = window.window_id, block_id = window.block_ids[1] }
  end

  local created, err
  if to == "tab" then
    local current, names = tab_names(ctx)
    created, err = rex.call("session.new_window", {
      session_id = ctx.session_id,
      window_label = current and next_name(current, names),
      layout = layout,
    })
  else
    created, err = rex.call("session.new_split", {
      session_id = ctx.session_id,
      anchor_id = ctx.block_id,
      direction = splits[to].direction,
      side = splits[to].side,
      focus = true,
      layout = layout,
    })
  end
  if not created then return nil, err end
  return { session_id = ctx.session_id, window_id = created.window_id, block_id = created.block_ids[1] }
end

function M.fork(ctx, to)
  if to ~= "tab" and to ~= "session" and not splits[to] then
    error("Fork agent: unknown place " .. tostring(to), 0)
  end
  local agent = find_agent(ctx)
  local copy_id = take_recent_copy(ctx.block_id)
  local pane, err = open_pane(ctx, rex.layout.block{
    flavor = "com.superlogical.terminal.shell",
    options = { cwd = agent.cwd, initial_input = agent.command .. "\n" },
  }, to)
  if not pane then error("Fork agent: " .. tostring(err), 0) end

  if copy_id then
    local started, start_err = rex.exec.start({
      rex_bin, "do", "-s", pane.session_id, scripts .. "/paste_quote.lua",
      "source_session=" .. ctx.session_id,
      "source=" .. ctx.block_id,
      "target=" .. pane.block_id,
      "id=" .. copy_id,
    }, { detach = true, stdout = false, stderr = false })
    if not started then error("Fork agent: " .. tostring(start_err), 0) end
  end
  pane.quoted = copy_id ~= nil
  return pane
end

function M.split_key(to)
  return function(ctx)
    M.fork(ctx, to)
    return true
  end
end

function M.start_watcher()
  -- The server may not accept connections yet while it loads this file.
  local retry = 'mkdir -p "$1"; for _ in 1 2 3 4 5; do "$3" --autostart=false do "$2" state="$1" --all && exit; sleep 2; done'
  local started, err = rex.exec.start(
    { "/bin/sh", "-c", retry, "sh", state, scripts .. "/watch_copies.lua", rex_bin },
    { detach = true, stdout = false, stderr = false })
  if not started then rex.log("warn", "agent_fork: " .. tostring(err)) end
end

rex.action{
  name = "fork_agent",
  title = "Fork Agent",
  description = "Fork the Claude Code or Codex conversation. Text copied in the last seconds becomes a quote in the input.",
  category = "Pane",
  keywords = "claude codex fork branch conversation session",
  args = {
    type = "object",
    properties = {
      to = { type = "string", enum = { "left", "right", "up", "down", "tab", "session" } },
    },
  },
  run = function(ctx, args)
    local to = args.to or "right"
    local pane = M.fork(ctx, to)
    if (to == "tab" or to == "session") and (ctx.origin == "key" or ctx.origin == "palette") then
      rex.client.queue("session.select", { session_id = pane.session_id, window_id = pane.window_id })
    end
    return pane
  end,
}

return M
