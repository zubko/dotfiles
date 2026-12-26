local M = {}

function M.quote(text)
  local lines = {}
  for line in (text:gsub("%s+$", "") .. "\n"):gmatch("(.-)\r?\n") do
    line = line:gsub("[%z\1-\8\11-\31\127]", "")
    lines[#lines + 1] = (("> " .. line):gsub("%s+$", ""))
  end
  -- Without an empty line, Markdown reads the next typed line as part of the quote.
  return table.concat(lines, "\n") .. "\n\n"
end

function M.count(screen, text)
  local total, from = 0, 1
  while true do
    local _, last = screen:find(text, from, true)
    if not last then return total end
    total, from = total + 1, last + 1
  end
end

-- Claude Code shows a long paste as "[Pasted text #1 +5 lines]" until the same text is pasted again.
function M.count_collapsed(screen)
  return M.count(screen, "[Pasted text #")
end

return M
