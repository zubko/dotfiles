local copy_path = rex.args.state .. "/last-copy"
local owner_path = rex.args.state .. "/watcher"
local token = string.format("%s-%d", tostring({}), os.time())

local function write(path, text)
  local file = assert(io.open(path, "w"))
  file:write(text, "\n")
  file:close()
end

rex.on("terminal.clipboard_written", function(ctx, ev)
  write(copy_path, string.format("%d %s %d", os.time(), ctx.block_id, ev.id))
end)

-- Every config reload starts a new watcher, so an older one must stop.
write(owner_path, token)
rex.every(2, function()
  local file = io.open(owner_path, "r")
  local owner = file and file:read("*l")
  if file then file:close() end
  if owner ~= token then rex.stop(0) end
end)
