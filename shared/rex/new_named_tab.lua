local terminal = "com.superlogical.terminal"

local function current_dir(ctx)
  local result = ctx.block_id and rex.block.call(terminal, "pwd", { block_id = ctx.block_id })
  if not result or not result.pwd then return nil end
  return (result.pwd:gsub("^file://[^/]*", ""):gsub("%%(%x%x)", function(hex)
    return string.char(tonumber(hex, 16))
  end))
end

rex.action{
  name = "new_named_tab",
  title = "New Named Tab…",
  description = "Ask for a name, then open a tab with it.",
  category = "Tab",
  run = function(ctx)
    local answer, reason, detail = rex.ui.input{ title = "Tab name", confirm = "Open tab" }
    if not answer then
      if reason == "cancelled" then return end
      error("New named tab: " .. tostring(detail or reason), 0)
    end

    local name = answer:match("^%s*(.-)%s*$")
    local tab, err = rex.session.new_window{
      window_label = name ~= "" and name or nil,
      layout = rex.layout.block{ flavor = terminal .. ".shell", options = { cwd = current_dir(ctx) } },
    }
    if not tab then error("New named tab: " .. tostring(err), 0) end

    if ctx.origin == "key" or ctx.origin == "palette" then
      -- The app does not switch to the new tab when it gets session.select right after the prompt closes.
      rex.exec({ "/bin/sleep", "0.3" })
      rex.client.queue("session.select", { session_id = ctx.session_id, window_id = tab.window_id })
    end
  end,
}
