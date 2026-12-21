-- Herdr's resize mode
rex.mode("resize", { exclusive = true })
rex.bind("resize/enter", "client.mode.exit")
rex.bind("resize/escape", "client.mode.exit")
rex.bind("ctrl+space>alt+r", "client.mode.enter", { name = "resize" })
rex.bind("resize/left", "pane.resize", { direction = "left" })
rex.bind("resize/down", "pane.resize", { direction = "down" })
rex.bind("resize/up", "pane.resize", { direction = "up" })
rex.bind("resize/right", "pane.resize", { direction = "right" })

-- Focus a pane by name, fzf-style: lists every pane in every session with its
-- folder, lets you filter, and jumps to the chosen one (switching sessions and
-- tabs). rex.ui.pick is Rex's built-in fuzzy picker in the command palette.
rex.action{
  name  = "pane_picker",
  title = "Go to Pane…",
  run   = function(ctx, args)
    -- See every session, not just this one.
    rex.call("session.attach_all", { event_scope = "session" })

    local function folder_of(url)
      if not url then return "" end
      local path = url:match("^file://[^/]*(/.*)$") or url
      path = path:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end)
      path = path:gsub("/+$", "")
      return path:match("([^/]+)$") or ""
    end

    local items = {}
    for _, s in ipairs(rex.call("session.list", {}).sessions or {}) do
      local v = rex.session.view{ session_id = s.session_id }
      for widx, w in ipairs(v and v.windows or {}) do
        for _, layer in ipairs(w.layers or {}) do
          for _, b in ipairs(layer.blocks or {}) do
            local r = rex.call("com.superlogical.terminal.pwd",
              { session_id = s.session_id, block_id = b.block_id, args = {} })
            local folder = folder_of(r and r.pwd)
            local focused = (w.focused_block_id == b.block_id)
            table.insert(items, {
              id       = s.session_id .. "|" .. b.block_id,
              title    = (folder ~= "" and folder or (w.label or "tab")) .. (focused and "  •" or ""),
              subtitle = s.label .. " · tab " .. widx,
              icon     = "terminal",
            })
          end
        end
      end
    end
    if #items == 0 then return end

    local choice = rex.ui.pick{
      title       = "Go to Pane",
      placeholder = "Filter panes…",
      confirm     = "Go",
      items       = items,
    }
    if choice == nil then return end
    local sid, bid = choice:match("^(.-)|(.+)$")

    -- Focus the pane and find the window it lives in.
    local v = rex.session.view{ session_id = sid }
    local wid
    for _, w in ipairs(v and v.windows or {}) do
      for _, layer in ipairs(w.layers or {}) do
        for _, b in ipairs(layer.blocks or {}) do
          if b.block_id == bid then wid = w.window_id end
        end
      end
    end
    rex.session.focus_block{ session_id = sid, block_id = bid }
    -- Show that session and window in the app.
    rex.client.queue("session.select", { session_id = sid, window_id = wid })
  end,
}

rex.bind("ctrl+space>p", "pane_picker")

-- Herdr prefix (ctrl+space)
rex.bind("ctrl+space>ctrl+space", "pane.send_key", { key = "ctrl+space" })
rex.bind("ctrl+space>d", "pane.split", { direction = "right" })
rex.bind("ctrl+space>shift+d", "pane.split", { direction = "down" })
rex.bind("ctrl+space>right", "pane.focus", { direction = "right" })
rex.bind("ctrl+space>left", "pane.focus", { direction = "left" })
rex.bind("ctrl+space>up", "client.tab.previous")
rex.bind("ctrl+space>down", "client.tab.next")
rex.bind("ctrl+space>shift+p", "pane.close")
rex.bind("ctrl+space>t", "client.tab.new")
rex.bind("ctrl+space>shift+t", "client.tab.close")
rex.bind("ctrl+space>shift+.", "client.tab.next")
rex.bind("ctrl+space>shift+,", "client.tab.previous")
rex.bind("ctrl+space>w", "session.new")

-- Switch tabs by number: option+1..4 goes to tab 1..4 of the current session.
for i = 1, 9 do
  rex.bind("alt+" .. i, "client.tab.goto", { index = i })
end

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

-- Rename the current branch of the focused terminal's repo, showing the
-- current name prefilled in the palette.
rex.action{
  name  = "git_rename_branch",
  title = "Git: Rename Branch…",
  run   = function(ctx, args)
    local dir = focused_dir()

    local r, err = rex.exec({ "git", "branch", "--show-current" }, { cwd = dir })
    if r == nil then error(err, 0) end
    if not r.ok then error(r.stderr:match("^%s*(.-)%s*$"), 0) end
    local current = r.stdout:match("^%s*(.-)%s*$")
    if current == "" then
      error("no branch is checked out (detached HEAD?)", 0)
    end

    local input, why = rex.ui.input{
      title       = "Rename branch",
      placeholder = "new name",
      value       = current,
      confirm     = "Rename",
    }
    if input == nil then return end
    local name = input:match("^%s*(.-)%s*$")
    if name == "" or name == current then return end

    local r2, err2 = rex.exec({ "git", "branch", "-m", name }, { cwd = dir })
    if r2 == nil then error(err2, 0) end
    if not r2.ok then error(r2.stderr:match("^%s*(.-)%s*$"), 0) end

    -- Confirm the rename in the palette result.
    local r3 = rex.exec({ "git", "branch", "--show-current" }, { cwd = dir })
    local now = r3 and r3.ok and r3.stdout:match("^%s*(.-)%s*$") or "?"
    rex.log("info", "renamed " .. current .. " → " .. now)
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

-- Rename the current tab to its focused pane's folder.
-- rex/tab-name.lua does the same continuously for every tab.
rex.action{
  name  = "auto_rename_tab",
  title = "Auto Rename Tab",
  run   = function(ctx, args)
    -- The running process knows its folder even if the shell never reports it.
    local p = rex.block.call(terminal, "process", {})
    local dir = (p and p.foreground and p.foreground.cwd) or focused_dir()
    local folder = dir:match("([^/]+)/*$")
    if not folder then error("no folder name for " .. dir, 0) end

    local view, err = rex.session.view{ session_id = ctx.session_id }
    if not view then error(err, 0) end
    for _, w in ipairs(view.windows or {}) do
      for _, layer in ipairs(w.layers or {}) do
        for _, b in ipairs(layer.blocks or {}) do
          if b.block_id == ctx.block_id then
            local ok, e = rex.session.set_window_label{
              session_id = ctx.session_id, window_id = w.window_id, label = folder,
            }
            if not ok then error(e, 0) end
            return
          end
        end
      end
    end
    error("could not find the current tab", 0)
  end,
}

-- Shortcuts for the actions above
rex.bind("ctrl+space>r", "auto_rename_tab")
rex.bind("ctrl+space>z", "open_zed_here")
rex.bind("ctrl+space>f", "open_fork_here")
rex.bind("ctrl+space>m", "git_rename_branch")
rex.bind("ctrl+space>n", "git_new_branch")
