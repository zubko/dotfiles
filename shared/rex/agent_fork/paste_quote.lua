local quotes = require("quote")
local terminal = "com.superlogical.terminal"
local args = rex.args
local ready_timeout = 60

local function call(method, session_id, block_id, params)
  return rex.call("block.method", {
    session_id = session_id,
    block_id = block_id,
    method = method,
    args = params,
  })
end

local function read_copy()
  local parts, offset = {}, 0
  repeat
    local chunk, err = call("clipboard_read", args.source_session, args.source, { id = tonumber(args.id), offset = offset })
    if not chunk then error(err, 0) end
    parts[#parts + 1] = chunk.data
    offset = offset + #chunk.data
  until chunk.eof or #chunk.data == 0
  return table.concat(parts)
end

local function is_ready()
  local status = call("program_status", rex.session_id, args.target)
  for _, record in ipairs(status and status.records or {}) do
    if record.state == "idle" or record.state == "done" then return true end
  end
  return false
end

local attached, attach_err = rex.call("session.attach", { session_id = args.source_session })
if not attached then error(attach_err, 0) end
local text = "About this part of our conversation:\n" .. quotes.quote(read_copy())
local deadline = os.time() + ready_timeout
while not is_ready() do
  if os.time() > deadline then error("the forked agent did not become ready", 0) end
  rex.sleep(0.2)
end
rex.sleep(0.3)

local function paste()
  local sent, err = rex.call("block.event", {
    session_id = rex.session_id,
    block_id = args.target,
    event = { type = "paste", payload = { text = text } },
  })
  if not sent then error(err, 0) end
end

local function count_collapsed()
  local screen = call("format", rex.session_id, args.target)
  return quotes.count_collapsed(screen and screen.content or "")
end

local before = count_collapsed()
paste()
for _ = 1, 10 do
  rex.sleep(0.2)
  if count_collapsed() > before then
    paste()
    break
  end
end
