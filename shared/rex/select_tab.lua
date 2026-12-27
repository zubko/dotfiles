local function select_tab(ctx, session_id, window_id)
  if ctx.origin ~= "key" and ctx.origin ~= "palette" then return end
  -- The app does not switch to the tab when it gets session.select right after the prompt closes.
  rex.exec({ "/bin/sleep", "0.3" })
  rex.client.queue("session.select", { session_id = session_id, window_id = window_id })
end

return select_tab
