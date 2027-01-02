return function(ctx)
  local result = ctx.block_id and rex.call("block.method", {
    session_id = ctx.session_id,
    block_id = ctx.block_id,
    method = "pwd",
  })
  if not result or not result.pwd then return nil end
  return (result.pwd:gsub("^file://[^/]*", ""):gsub("%%(%x%x)", function(hex)
    return string.char(tonumber(hex, 16))
  end))
end
