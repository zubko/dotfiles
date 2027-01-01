local M = {}

-- nvim-treesitter master registers its handlers with `all = false` to get one node per capture.
-- Neovim 0.12 dropped that option and always passes a list of nodes, so the handlers crash.
M.setup = function()
  if vim.fn.has "nvim-0.12" == 0 then
    return
  end

  local query = require "vim.treesitter.query"

  for _, name in ipairs { "add_predicate", "add_directive" } do
    local register = query[name]

    query[name] = function(handler_name, handler, opts)
      if type(opts) ~= "table" or opts.all ~= false then
        return register(handler_name, handler, opts)
      end

      return register(handler_name, function(match, ...)
        local last_nodes = {}
        for id, nodes in pairs(match) do
          last_nodes[id] = nodes[#nodes]
        end
        return handler(last_nodes, ...)
      end, opts)
    end
  end
end

return M
