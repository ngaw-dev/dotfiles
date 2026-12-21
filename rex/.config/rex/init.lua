-- Herdr's resize mode
rex.mode("resize", { exclusive = true })
rex.bind("resize/enter", "client.mode.exit")
rex.bind("resize/escape", "client.mode.exit")
rex.bind("ctrl+space>alt+r", "client.mode.enter", { name = "resize" })
rex.bind("resize/left", "pane.resize", { direction = "left" })
rex.bind("resize/down", "pane.resize", { direction = "down" })
rex.bind("resize/up", "pane.resize", { direction = "up" })
rex.bind("resize/right", "pane.resize", { direction = "right" })

-- Herdr prefix (ctrl+space)
rex.bind("ctrl+space>ctrl+space", "pane.send_key", { key = "ctrl+space" })
rex.bind("ctrl+space>d", "pane.split", { direction = "right" })
rex.bind("ctrl+space>shift+d", "pane.split", { direction = "down" })
rex.bind("ctrl+space>right", "pane.focus", { direction = "right" })
rex.bind("ctrl+space>left", "pane.focus", { direction = "left" })
rex.bind("ctrl+space>shift+p", "pane.close")
rex.bind("ctrl+space>t", "client.tab.new")
rex.bind("ctrl+space>shift+t", "client.tab.close")
rex.bind("ctrl+space>r", "client.tab.rename")
rex.bind("ctrl+space>shift+.", "client.tab.next")
rex.bind("ctrl+space>shift+,", "client.tab.previous")
rex.bind("ctrl+space>w", "session.new")

-- iTerm2 keys that send a single control character
rex.bind("cmd+backspace", "pane.send_key", { key = "ctrl+u" })
rex.bind("cmd+left", "pane.send_key", { key = "ctrl+a" })
rex.bind("cmd+right", "pane.send_key", { key = "ctrl+e" })
rex.bind("delete", "pane.send_key", { key = "ctrl+d" })

-- Working directory the focused terminal last reported
local terminal = "com.superlogical.terminal"
-- pwd is left out until the shell reports a directory (OSC 7); then fall
-- back to the terminal's child process, whose cwd is always readable.
local function focused_dir()
  local r = rex.block.call(terminal, "pwd", {})
  local dir = r and r.pwd
  if dir then
    dir = dir:match("^file://[^/]*(/.*)$") or dir
    dir = dir:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end)
  else
    local p = rex.block.call(terminal, "process", {})
    dir = p and ((p.foreground and p.foreground.cwd) or (p.child and p.child.cwd))
  end
  if type(dir) ~= "string" or dir == "" then
    error("could not find the focused terminal's working directory", 0)
  end
  return dir
end

rex.action{
  name  = "git_new_branch",
  title = "Git: New Branch…",
  run   = function(ctx, args)
    local input, why = rex.ui.input{
      title       = "New branch",
      placeholder = "feature/…",
      value       = "feature/",
      confirm     = "Create branch",
    }
    if input == nil then return end
    local name = input:match("^%s*(.-)%s*$")
    if name == "" then return end

    local dir = focused_dir()
    local r, err = rex.exec({ "git", "switch", "-c", name }, { cwd = dir })
    if r == nil then error(err, 0) end
    if not r.ok then error(r.stderr:match("^%s*(.-)%s*$"), 0) end
  end,
}

rex.action{
  name  = "open_zed_here",
  title = "Open Zed for Current Folder",
  run   = function(ctx, args)
    local dir = focused_dir()
    local r, err = rex.exec({ "/usr/local/bin/zed", "." }, { cwd = dir })
    if r == nil then error(err, 0) end
    if not r.ok then error(r.stderr:match("^%s*(.-)%s*$"), 0) end
  end,
}

rex.bind("cmd+`", "open_zed_here")

rex.action{
  name  = "open_fork_here",
  title = "Open Fork for Current Folder",
  run   = function(ctx, args)
    local dir = focused_dir()
    local r, err = rex.exec({ "/usr/local/bin/fork", "." }, { cwd = dir })
    if r == nil then error(err, 0) end
    if not r.ok then error(r.stderr:match("^%s*(.-)%s*$"), 0) end
  end,
}

rex.bind("cmd+'", "open_fork_here")
