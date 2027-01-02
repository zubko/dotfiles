local agent_fork = require("agent_fork")
local paste_as_quote = require("paste_as_quote")
require("new_named")
require("file_browser")
local recent_tabs = require("recent_tabs")
require("resume_rules")
agent_fork.start_watcher()
recent_tabs.start_watcher()

rex.bind("shift+cmd+f", agent_fork.split_key("right"))

local fork_keys = {
  left = { "h", "left" },
  down = { "j", "down" },
  up = { "k", "up" },
  right = { "l", "right", "f" },
}
for direction, keys in pairs(fork_keys) do
  for _, key in ipairs(keys) do
    rex.bind("ctrl+shift+f>" .. key, agent_fork.split_key(direction))
  end
end
rex.bind("ctrl+shift+f>t", "fork_agent", { to = "tab" })
rex.bind("ctrl+shift+f>s", "fork_agent", { to = "session" })

rex.bind("shift+cmd+[Quote]", paste_as_quote.key)
rex.bind("shift+cmd+e", "file_browser")
rex.bind("cmd+t", "new_named_tab")
rex.bind("cmd+n", "new_named_session")
rex.bind("shift+cmd+r", "client.tab.rename")
rex.bind("alt+cmd+r", "session.rename")
-- Rex runs the last binding whose action is available, and the client.list actions need an open list.
rex.bind("cmd+p", "recent_tabs")
rex.bind("cmd+p", "client.list.next")
rex.bind("shift+cmd+p", "client.list.previous")
