local history = require("history")

local owner_path = history.dir .. "/watcher"
local token = string.format("%s-%d", tostring({}), os.time())
local active = {}

local function remember_active(session_id)
  local view = rex.call("session.view", { session_id = session_id })
  active[session_id] = active[session_id] or (view and view.active_window_id)
end

-- The script can read the other sessions only after its first run has ended.
rex.after(0, function()
  local list = rex.call("session.list", {})
  for _, session in ipairs(list and list.sessions or {}) do remember_active(session.session_id) end
end)

-- A new session sends no active_window_changed for its first tab.
rex.on("session_created", function(ctx, ev)
  remember_active(ev.session.session_id)
end)

rex.on("active_window_changed", function(ctx, ev)
  -- Rex sends no event when the app shows another session, so the tab that was open there is not in the history yet.
  -- After a pick in the list, the new tab is already on top, and nobody saw the previous tab.
  local previous = active[ctx.session_id]
  if previous and history.read()[1] ~= ev.window_id then history.add(previous) end
  if ev.window_id then history.add(ev.window_id) end
  active[ctx.session_id] = ev.window_id
end)

-- Every config reload starts a new watcher, so an older one must stop.
local file = assert(io.open(owner_path, "w"))
file:write(token, "\n")
file:close()
rex.every(2, function()
  local owner_file = io.open(owner_path, "r")
  local owner = owner_file and owner_file:read("*l")
  if owner_file then owner_file:close() end
  if owner ~= token then rex.stop(0) end
end)
