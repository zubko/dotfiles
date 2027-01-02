local current_dir = require("current_dir")

rex.action{
  name = "file_browser",
  title = "File Browser",
  description = "Open the file browser in a floating pane, in the folder of the current pane.",
  category = "Pane",
  keywords = "files explorer folder finder floating",
  run = function(ctx)
    local dir = current_dir(ctx)
    local pane = ctx.block_id and rex.call("session.describe_block", {
      session_id = ctx.session_id,
      block_id = ctx.block_id,
    })
    local layer, err = rex.call("session.new_layer", {
      session_id = ctx.session_id,
      window_id = pane and pane.block.window_id,
      bounds = { 0.1, 0.05, 0.8, 0.9 },
      focus = true,
      layout = rex.layout.block{
        flavor = "com.superlogical.fs.browser",
        options = dir and { working_dir = dir },
      },
    })
    if not layer then error("File browser: " .. tostring(err), 0) end
  end,
}
