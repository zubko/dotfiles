local select_tab = require("select_tab")

local terminal = "com.superlogical.terminal"
local shell = terminal .. ".shell"

local function current_dir(ctx)
  local result = ctx.block_id and rex.block.call(terminal, "pwd", { block_id = ctx.block_id })
  if not result or not result.pwd then return nil end
  return (result.pwd:gsub("^file://[^/]*", ""):gsub("%%(%x%x)", function(hex)
    return string.char(tonumber(hex, 16))
  end))
end

local function ask_name(prompt)
  local answer, reason, detail = rex.ui.input(prompt)
  if answer then return answer:match("^%s*(.-)%s*$") end
  if reason ~= "cancelled" then error(prompt.title .. ": " .. tostring(detail or reason), 0) end
end

rex.action{
  name = "new_named_tab",
  title = "New Named Tab…",
  description = "Ask for a name, then open a tab with it.",
  category = "Tab",
  run = function(ctx)
    local name = ask_name{ title = "Tab name", confirm = "Open tab" }
    if not name then return end

    local tab, err = rex.session.new_window{
      window_label = name ~= "" and name or nil,
      layout = rex.layout.block{ flavor = shell, options = { cwd = current_dir(ctx) } },
    }
    if not tab then error("New named tab: " .. tostring(err), 0) end
    select_tab(ctx, ctx.session_id, tab.window_id)
  end,
}

rex.action{
  name = "new_named_session",
  title = "New Named Session…",
  description = "Ask for a name, then create a session with it.",
  category = "Session",
  run = function(ctx)
    local name = ask_name{ title = "Session name", confirm = "Create session" }
    if not name then return end

    local session, err = rex.call("session.create", {
      label = name ~= "" and name or nil,
      initial_windows = { { layout = rex.layout.block{ flavor = shell } } },
    })
    if not session then error("New named session: " .. tostring(err), 0) end
    select_tab(ctx, session.session_id, session.initial_windows[1].window_id)
  end,
}
