-- Migrated from tmux, Herdr (~/.config/herdr/config.toml) and Ghostty.

-- cmd+k clears the terminal (by decision); the session picker moves to shift+cmd+k.
rex.bind("cmd+k", "com.superlogical.terminal.clear")
rex.bind("shift+cmd+k", "session.switch")

-- Herdr resize mode
rex.mode("resize", { exclusive = true })
rex.bind("resize/enter", "client.mode.exit")
rex.bind("resize/escape", "client.mode.exit")
rex.bind("ctrl+space>alt+r", "client.mode.enter", { name = "resize" })
rex.bind("resize/left", "pane.resize", { direction = "left" })
rex.bind("resize/down", "pane.resize", { direction = "down" })
rex.bind("resize/up", "pane.resize", { direction = "up" })
rex.bind("resize/right", "pane.resize", { direction = "right" })

-- Herdr bindings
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
