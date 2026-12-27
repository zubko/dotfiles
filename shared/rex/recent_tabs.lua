local agent_fork = require("agent_fork")
local history = require("recent_tabs.history")
local select_tab = require("select_tab")

local M = {}

local watcher = (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/rex/recent_tabs/watch_visits.lua"

local function live_tabs(current_session_id)
  local list, err = rex.call("session.list", {})
  if not list then error("Recent tabs: " .. tostring(err), 0) end
  local tabs, current = {}, nil
  for _, session in ipairs(list.sessions or {}) do
    local view, view_err = rex.call("session.view", { session_id = session.session_id })
    if not view then rex.log("warn", "recent_tabs: " .. session.label .. ": " .. tostring(view_err)) end
    for _, window in ipairs(view and view.windows or {}) do
      tabs[#tabs + 1] = {
        id = window.window_id,
        session_id = session.session_id,
        name = agent_fork.tab_name(session.session_id, window) or window.label,
        session_name = session.label,
      }
    end
    if view and session.session_id == current_session_id then current = view.active_window_id end
  end
  return tabs, current
end

local function sort_by_visit(tabs)
  local visits, rank = history.read(), {}
  for i, window_id in ipairs(visits) do rank[window_id] = i end
  for i, tab in ipairs(tabs) do tab.rank = rank[tab.id] or #visits + i end
  table.sort(tabs, function(a, b) return a.rank < b.rank end)
end

rex.action{
  name = "recent_tabs",
  title = "Recent Tabs…",
  description = "Pick a tab from all sessions, last visited first.",
  category = "Tab",
  keywords = "history switch",
  run = function(ctx)
    local tabs, current = live_tabs(ctx.session_id)
    if current then history.add(current) end
    sort_by_visit(tabs)

    local items, sessions = {}, {}
    for _, tab in ipairs(tabs) do
      if tab.id ~= current then
        items[#items + 1] = { id = tab.id, title = tab.name, subtitle = tab.session_name }
        sessions[tab.id] = tab.session_id
      end
    end

    local window_id, reason, detail = rex.ui.pick{ title = "Recent tabs", items = items, timeout = 60 }
    if not window_id then
      if reason == "cancelled" or reason == "timeout" or reason == "busy" then return end
      error("Recent tabs: " .. tostring(detail or reason), 0)
    end
    history.add(window_id)
    select_tab(ctx, sessions[window_id], window_id)
  end,
}

function M.start_watcher()
  -- The server may not accept connections yet while it loads this file.
  local retry = 'mkdir -p "$1"; for _ in 1 2 3 4 5; do "$3" --autostart=false do "$2" --all && exit; sleep 2; done'
  local started, err = rex.exec.start(
    { "/bin/sh", "-c", retry, "sh", history.dir, watcher, agent_fork.rex_bin },
    { detach = true, stdout = false, stderr = false })
  if not started then rex.log("warn", "recent_tabs: " .. tostring(err)) end
end

return M
