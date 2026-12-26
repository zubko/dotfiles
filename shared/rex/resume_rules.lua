local function resume(name, rule)
  rule.dir = "~/projects"
  rule.detect = true
  rex.set("resume.trust." .. name, rule)
end

resume("bun-dev", { command = { "bun", "run", "dev" } })

resume("make-serve", { command = { "make", "records-serve" } })

resume("lookaround-server", {
  command = { "Python", "lookaround_server.py" },
  -- The process of a venv Python does not show the venv path.
  run = { ".venv/bin/python", "lookaround_server.py" },
})
