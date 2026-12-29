-- open: "float", "tab" or "split" runs cmd in a new pane; without it, cmd runs
--       in the background, for up to 30 seconds
-- keep: with open, wait for a key when cmd finishes, not only when it fails
local favorites = {
  { title = "Zed: existing",  cmd = "zed --existing ." },
  { title = "Zed: new", cmd = "zed --new ." },
  { title = "Fork: new", cmd = "fork ." },
  { title = "Finder: open here", cmd = "open ." },
  { title = "Lazygit", cmd = "lazygit", open = "float" },
}

local function pane_cwd()
  local p, err = rex.block.call("com.superlogical.terminal", "process", {})
  if not p then error(err, 0) end
  return p.foreground and p.foreground.cwd or p.home
end

local function open_pane(f)
  local wait = f.keep and "; read -sk1 '?Press any key.'"
    or " || read -sk1 '?Command failed. Press any key.'"
  local layout = { block = {
    flavor = "com.superlogical.terminal.shell",
    -- -i loads .zshrc for aliases
    options = { cwd = pane_cwd(), command = { "/bin/zsh", "-ic", f.cmd .. wait } },
  } }
  local r, err
  if f.open == "tab" then
    r, err = rex.session.new_window{ layout = layout }
  elseif f.open == "split" then
    r, err = rex.session.new_split{ direction = "horizontal", side = "after", focus = true, layout = layout }
  else
    -- x, y, width, height as window fractions
    r, err = rex.session.new_layer{ bounds = { 0.05, 0.05, 0.9, 0.9 }, focus = true, layout = layout }
  end
  if not r then error(err, 0) end
  -- WORKAROUND (Rex 1.0.2, December 2026): about 0.1s after a pane opens from
  -- rex.ui.pick, focus jumps back to the old pane, despite focus = true above.
  -- So focus the new pane again after that. To check whether Rex has fixed it,
  -- delete these lines, reload, and see if a picked pane keeps focus.
  local refocus = 'sleep 0.3 && rex focus -s "$0" "$0"'
  rex.exec.start({ "/bin/zsh", "-lc", refocus, r.block_ids[1] }, { detach = true })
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
    for _, f in ipairs(favorites) do
      if f.cmd == cmd and f.open then return open_pane(f) end
    end
    local r, err = rex.exec({ "/bin/zsh", "-lc", cmd }, { cwd = pane_cwd() })
    if not r then error(err, 0) end
    if not r.ok then error(r.stderr, 0) end
    return { output = r.stdout }
  end,
}

rex.action{
  name  = "floating_shell",
  title = "Open Floating Shell",
  run   = function()
    -- x, y, width, height as window fractions
    local r, err = rex.session.new_layer{ bounds = { 0.05, 0.05, 0.9, 0.9 }, focus = true, layout = { block = {
      flavor = "com.superlogical.terminal.shell",
      options = { cwd = pane_cwd() },
    } } }
    if not r then error(err, 0) end
  end,
}

rex.bind("cmd+shift+e", "favorites")
rex.bind("cmd+shift+;", "floating_shell")
