local favorites = {
  { title = "Zed: existing",  cmd = "zed --existing ." },
  { title = "Zed: new", cmd = "zed --new ." },
  { title = "Fork: new", cmd = "fork ." },
  { title = "Finder: open here", cmd = "open ." },
}

local function pane_cwd()
  local p, err = rex.block.call("com.superlogical.terminal", "process", {})
  if not p then error(err, 0) end
  return p.foreground and p.foreground.cwd or p.home
end

rex.action{
  name  = "favorites",
  title = "Open Here…",
  args  = { cmd = "string?" },
  run   = function(ctx, args)
    local cmd = args.cmd
    if not cmd then
      local items = {}
      for _, f in ipairs(favorites) do
        items[#items + 1] = { id = f.cmd, title = f.title, detail = f.cmd }
      end
      cmd = rex.ui.pick{ title = "Open Here", items = items }
      if not cmd then return end
    end
    local r, err = rex.exec({ "/bin/zsh", "-lc", cmd }, { cwd = pane_cwd() })
    if not r then error(err, 0) end
    if not r.ok then error(r.stderr, 0) end
    return { output = r.stdout }
  end,
}

rex.bind("cmd+shift+e", "favorites")
