local M = {}

local max_visits = 200
local token = string.format("%s-%d", tostring({}):match("%w+$"), os.time())

M.dir = (os.getenv("XDG_STATE_HOME") or os.getenv("HOME") .. "/.local/state") .. "/rex-recent-tabs"

local path = M.dir .. "/history"

function M.read()
  local window_ids = {}
  local file = io.open(path, "r")
  if not file then return window_ids end
  for line in file:lines() do window_ids[#window_ids + 1] = line end
  file:close()
  return window_ids
end

function M.add(window_id)
  local lines = { window_id }
  for _, other in ipairs(M.read()) do
    if other ~= window_id and #lines < max_visits then lines[#lines + 1] = other end
  end
  local temp_path = path .. "." .. token
  local file = assert(io.open(temp_path, "w"))
  file:write(table.concat(lines, "\n"), "\n")
  file:close()
  assert(os.rename(temp_path, path))
end

return M
