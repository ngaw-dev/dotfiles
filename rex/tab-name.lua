-- Auto-rename tabs (windows) to the folder name of the focused pane.
-- Runs in every session on this server, including ones created later.
-- Trigger: rex do ~/dotfiles/rex/tab-name.lua
-- Stop:    Ctrl-C, or close the terminal running it.

local function folder_of(url)
  -- pwd events look like file://hostname/Users/you/project
  local path = url:match("^file://[^/]*(/.*)$") or url
  path = path:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end)
  path = path:gsub("/+$", "")            -- drop trailing slashes
  return path:match("([^/]+)$") or path  -- last path segment
end

local function tab_rename_from_pwd(ctx, ev)
  local folder = folder_of(ev.pwd)
  if not folder or folder == "" then return end
  -- Find which window the changed pane belongs to.
  local view, err = rex.session.view{ session_id = ctx.session_id }
  if not view then return end
  for _, w in ipairs(view.windows or {}) do
    local in_window = false
    for _, layer in ipairs(w.layers or {}) do
      for _, b in ipairs(layer.blocks or {}) do
        if b.block_id == ctx.block_id then in_window = true; break end
      end
      if in_window then break end
    end
    if in_window then
      if w.label ~= folder then
        rex.session.set_window_label{
          session_id = ctx.session_id,
          window_id  = w.window_id,
          label      = folder,
        }
      end
      return
    end
  end
end

rex.on("terminal.pwd_changed", tab_rename_from_pwd)
