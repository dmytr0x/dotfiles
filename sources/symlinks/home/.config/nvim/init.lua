-- ============================================================
-- SECTION 1: OPTIONS
-- ============================================================
do
  vim.loader.enable()

  -- Experimental message/cmdline UI: no "Press ENTER" prompts, `g<` opens the message pager.
  require('vim._core.ui2').enable {}

  -- Must be set before plugins load, otherwise they map with the wrong leader.
  vim.g.mapleader = ' '
  vim.g.maplocalleader = ' '

  vim.o.number = true
  vim.o.relativenumber = true

  -- Relative numbers in NORMAL mode, absolute numbers in INSERT mode.
  vim.api.nvim_create_autocmd({ "InsertEnter", "InsertLeave" }, {
    callback = function(event)
      vim.wo.relativenumber = event.event == "InsertLeave"
    end,
  })

  vim.o.mouse = 'a'

  -- Default statusline prefixed with the git branch and diff counts from gitsigns.
  vim.o.statusline = "%(%{get(b:,'gitsigns_head','')} %{get(b:,'gitsigns_status','')} %)" .. vim.go.statusline

  vim.o.winborder = 'rounded'

  -- Deferred because setting the clipboard can slow down startup.
  vim.schedule(function() vim.o.clipboard = 'unnamedplus' end)

  vim.o.breakindent = true
  vim.o.undofile = true

  -- Case-insensitive search unless the term has \C or a capital letter.
  vim.o.ignorecase = true
  vim.o.smartcase = true

  vim.o.signcolumn = 'yes'
  vim.o.updatetime = 250
  vim.o.timeoutlen = 500
  vim.o.splitright = true
  vim.o.splitbelow = true

  vim.o.list = true
  vim.opt.listchars = { tab = '» ', trail = '·', nbsp = '␣' }

  vim.o.inccommand = 'split'
  vim.o.cursorline = true
  vim.o.scrolloff = 10

  -- Ask to save instead of failing on commands like `:q` with unsaved changes.
  vim.o.confirm = true
end

-- ============================================================
-- SECTION 2: KEYMAPS & AUTOCMDS
-- ============================================================
do
  vim.keymap.set('n', '<Esc>', '<cmd>nohlsearch<CR>')

  vim.diagnostic.config {
    update_in_insert = false,
    severity_sort = true,
    float = { source = 'if_many' },
    underline = { severity = { min = vim.diagnostic.severity.WARN } },
    virtual_text = true,
    virtual_lines = false,

    -- Open the float when jumping with `[d` and `]d`.
    jump = {
      on_jump = function(_, bufnr)
        vim.diagnostic.open_float {
          bufnr = bufnr,
          scope = 'cursor',
          focus = false,
        }
      end,
    },
  }

  vim.keymap.set('n', '<leader>d', function() Snacks.picker.diagnostics_buffer() end, { desc = 'Buffer [D]iagnostics' })
  vim.keymap.set('n', '<leader>q', '<Cmd>q<CR>', { desc = 'Quit' })

  local function copy_path(mods)
    local path = vim.fn.expand('%' .. mods)
    vim.fn.setreg('+', path)
    vim.notify('Copied ' .. path)
  end
  vim.keymap.set('n', '<leader>ypp', function() copy_path ':p' end, { desc = 'Copy absolute path' })
  vim.keymap.set('n', '<leader>ypr', function() copy_path ':.' end, { desc = 'Copy path relative to cwd' })

  -- Built-in directory browser: open the parent directory with the cursor on the current file.
  -- In a listing: <CR> open, a vsplit, o split, - parent, R reload. See `:help dir`
  vim.keymap.set('n', { '\\', '-' }, '<Plug>(nvim-dir-up)', { desc = 'Open parent directory' })

  -- May not work in every terminal emulator or tmux; <C-\><C-n> always works.
  vim.keymap.set('t', '<Esc><Esc>', '<C-\\><C-n>', { desc = 'Exit terminal mode' })

  vim.keymap.set('n', '<C-h>', '<C-w><C-h>', { desc = 'Move focus to the left window' })
  vim.keymap.set('n', '<C-l>', '<C-w><C-l>', { desc = 'Move focus to the right window' })
  vim.keymap.set('n', '<C-j>', '<C-w><C-j>', { desc = 'Move focus to the lower window' })
  vim.keymap.set('n', '<C-k>', '<C-w><C-k>', { desc = 'Move focus to the upper window' })

  vim.api.nvim_create_autocmd({ 'TextYankPost', 'TextPutPost' }, {
    desc = 'Highlight yanked and pasted text',
    group = vim.api.nvim_create_augroup('kickstart-highlight-yank', { clear = true }),
    callback = function() vim.hl.hl_op() end,
  })
end

-- ============================================================
-- SECTION 3: PLUGIN MANAGER
-- ============================================================
do
  -- `vim.pack` commands:
  --   :packupdate ++offline   inspect state and pending updates
  --   :packupdate             update plugins
  --   :restart, :packdel ++all  delete plugins removed from this file

  local function run_build(name, cmd, cwd)
    local result = vim.system(cmd, { cwd = cwd }):wait()
    if result.code ~= 0 then
      local stderr = result.stderr or ''
      local stdout = result.stdout or ''
      local output = stderr ~= '' and stderr or stdout
      if output == '' then output = 'No output from build command.' end
      vim.notify(('Build failed for %s:\n%s'):format(name, output), vim.log.levels.ERROR)
    end
  end

  -- Run plugin build steps after install or update.
  vim.api.nvim_create_autocmd('PackChanged', {
    callback = function(ev)
      local name = ev.data.spec.name
      local kind = ev.data.kind
      if kind ~= 'install' and kind ~= 'update' then return end

      if name == 'nvim-treesitter' then
        if not ev.data.active then vim.cmd.packadd 'nvim-treesitter' end
        vim.cmd 'TSUpdate'
        return
      end
    end,
  })
end

---@param repo string
---@return string
local function gh(repo) return 'https://github.com/' .. repo end

-- ============================================================
-- SECTION 4: UI / CORE UX PLUGINS
-- ============================================================
do
  vim.pack.add { gh 'lewis6991/gitsigns.nvim' }
  local gitsigns = require 'gitsigns'
  gitsigns.setup {
    signs = {
      add = { text = '+' }, ---@diagnostic disable-line: missing-fields
      change = { text = '~' }, ---@diagnostic disable-line: missing-fields
      delete = { text = '_' }, ---@diagnostic disable-line: missing-fields
      topdelete = { text = '‾' }, ---@diagnostic disable-line: missing-fields
      changedelete = { text = '~' }, ---@diagnostic disable-line: missing-fields
    },
    on_attach = function(bufnr)
      vim.keymap.set('n', ']c', function()
        if vim.wo.diff then
          vim.cmd.normal { ']c', bang = true }
        else
          gitsigns.nav_hunk 'next'
        end
      end, { desc = 'Jump to next git [c]hange', buf = bufnr })

      vim.keymap.set('n', '[c', function()
        if vim.wo.diff then
          vim.cmd.normal { '[c', bang = true }
        else
          gitsigns.nav_hunk 'prev'
        end
      end, { desc = 'Jump to previous git [c]hange', buf = bufnr })

      vim.keymap.set('v', '<leader>hs', function() gitsigns.stage_hunk { vim.fn.line '.', vim.fn.line 'v' } end, { desc = 'git [s]tage hunk', buf = bufnr })
      vim.keymap.set('v', '<leader>hr', function() gitsigns.reset_hunk { vim.fn.line '.', vim.fn.line 'v' } end, { desc = 'git [r]eset hunk', buf = bufnr })
      vim.keymap.set('n', '<leader>hs', gitsigns.stage_hunk, { desc = 'git [s]tage hunk', buf = bufnr })
      vim.keymap.set('n', '<leader>hr', gitsigns.reset_hunk, { desc = 'git [r]eset hunk', buf = bufnr })
      vim.keymap.set('n', '<leader>hS', gitsigns.stage_buffer, { desc = 'git [S]tage buffer', buf = bufnr })
      vim.keymap.set('n', '<leader>hR', gitsigns.reset_buffer, { desc = 'git [R]eset buffer', buf = bufnr })
      vim.keymap.set('n', '<leader>hp', gitsigns.preview_hunk, { desc = 'git [p]review hunk', buf = bufnr })
      vim.keymap.set('n', '<leader>hi', gitsigns.preview_hunk_inline, { desc = 'git preview hunk [i]nline', buf = bufnr })
      vim.keymap.set('n', '<leader>hb', function() gitsigns.blame_line { full = true } end, { desc = 'git [b]lame line', buf = bufnr })
      vim.keymap.set('n', '<leader>hd', gitsigns.diffthis, { desc = 'git [d]iff against index', buf = bufnr })
      vim.keymap.set('n', '<leader>hD', function() gitsigns.diffthis '~' end, { desc = 'git [D]iff against last commit', buf = bufnr })
      vim.keymap.set('n', '<leader>hQ', function() gitsigns.setqflist 'all' end, { desc = 'git hunk [Q]uickfix list (all files in repo)', buf = bufnr })
      vim.keymap.set('n', '<leader>hq', gitsigns.setqflist, { desc = 'git hunk [q]uickfix list (all changes in this file)', buf = bufnr })
      vim.keymap.set('n', '<leader>tb', gitsigns.toggle_current_line_blame, { desc = '[T]oggle git show [b]lame line', buf = bufnr })
      vim.keymap.set('n', '<leader>tw', gitsigns.toggle_word_diff, { desc = '[T]oggle git intra-line [w]ord diff', buf = bufnr })
      vim.keymap.set({ 'o', 'x' }, 'ih', gitsigns.select_hunk, { desc = 'text object [i]nside [h]unk', buf = bufnr })
    end,
  }

  -- [[ Lazygit ]]
  -- Runs through snacks.nvim (set up in SECTION 5), which opens files edited
  -- from lazygit in this Neovim instead of a nested one.

  -- Snacks writes generated colours to this file and appends it after the user
  -- config, so it would override the lazygit theme. Listing it first makes
  -- config.yml win while keeping the snacks editor integration.
  vim.env.LG_CONFIG_FILE = vim.fn.stdpath 'cache' .. '/lazygit-theme.yml,' .. vim.fn.expand '~/.config/lazygit/config.yml'

  local function lazygit(args) Snacks.lazygit { args = args } end

  -- Lazygit's --filter, --line-range and --blame read the file on disk,
  -- so the buffer is saved first to keep line numbers in sync.
  local function current_file()
    local path = vim.api.nvim_buf_get_name(0)
    if path == '' or vim.bo.buftype ~= '' then
      vim.notify('Current buffer is not a file', vim.log.levels.WARN)
      return nil
    end
    if vim.bo.modified then vim.cmd.write() end
    return path
  end

  vim.keymap.set('n', '<leader>gg', function() lazygit() end, { desc = '[G]it lazy[g]it' })
  vim.keymap.set('n', '<leader>gs', function() lazygit { 'status' } end, { desc = '[G]it [S]tatus' })
  vim.keymap.set('n', '<leader>gb', function() lazygit { 'branch' } end, { desc = '[G]it [B]ranches' })
  vim.keymap.set('n', '<leader>gl', function() Snacks.lazygit.log() end, { desc = '[G]it [L]og' })
  vim.keymap.set('n', '<leader>gS', function() lazygit { 'stash' } end, { desc = '[G]it [S]tash' })
  vim.keymap.set('n', '<leader>gL', function()
    local path = current_file()
    if path then lazygit { '--filter', path } end
  end, { desc = '[G]it [L]og for buffer' })
  vim.keymap.set('x', '<leader>gL', function()
    local first, last = vim.fn.line 'v', vim.fn.line '.'
    if first > last then first, last = last, first end
    vim.api.nvim_feedkeys(vim.keycode '<Esc>', 'nx', false)
    local path = current_file()
    if path then lazygit { '--filter', path, '--line-range', first .. ',' .. last } end
  end, { desc = '[G]it [L]og for selected lines' })
  vim.keymap.set('n', '<leader>gB', function()
    local path = current_file()
    if path then lazygit { '--blame', path .. ':' .. vim.fn.line '.' } end
  end, { desc = '[G]it [B]lame line' })

  vim.cmd.colorscheme('dmytr0x-dark-modern')
end

-- ============================================================
-- SECTION 5: SEARCH & NAVIGATION
-- ============================================================
do
  -- Picker keys: <a-h> toggles hidden files, <a-i> toggles ignored files, ? lists all keymaps.
  vim.pack.add { gh 'nvim-mini/mini.icons', gh 'folke/snacks.nvim' }
  require('mini.icons').setup()

  -- Modules not listed here stay disabled.
  require('snacks').setup {
    lazygit = {
      win = {
        -- Lazygit can change files on disk (checkout, rebase, discard).
        on_close = function() vim.cmd.checktime() end,
      },
    },
    picker = {
      -- Prompt on top, then results, then a preview below them.
      layouts = {
        vertical_large = {
          layout = {
            backdrop = false,
            width = 0.85,
            height = 0.85,
            box = 'vertical',
            border = true,
            title = '{title} {live} {flags}',
            title_pos = 'center',
            { win = 'input', height = 1, border = 'bottom' },
            { win = 'list', border = 'none' },
            { win = 'preview', title = '{preview}', height = 0.5, border = 'top' },
          },
        },
      },
      layout = { preset = 'vertical_large' },
      sources = {
        files = { hidden = true },
        grep = { hidden = true },
        grep_word = { hidden = true },
      },
    },
  }

  vim.keymap.set('n', '<leader>sh', function() Snacks.picker.help() end, { desc = '[S]earch [H]elp' })
  vim.keymap.set('n', '<leader>sk', function() Snacks.picker.keymaps() end, { desc = '[S]earch [K]eymaps' })
  vim.keymap.set('n', '<leader>sf', function() Snacks.picker.files() end, { desc = '[S]earch [F]iles' })
  vim.keymap.set('n', '<leader>ss', function() Snacks.picker.pickers() end, { desc = '[S]earch [S]elect Picker' })
  vim.keymap.set({ 'n', 'x' }, '<leader>sw', function() Snacks.picker.grep_word() end, { desc = '[S]earch current [W]ord' })
  vim.keymap.set('n', '<leader>sg', function() Snacks.picker.grep() end, { desc = '[S]earch by [G]rep' })
  vim.keymap.set('n', '<leader>sd', function() Snacks.picker.diagnostics() end, { desc = '[S]earch [D]iagnostics' })
  vim.keymap.set('n', '<leader>sr', function() Snacks.picker.resume() end, { desc = '[S]earch [R]esume' })
  vim.keymap.set('n', '<leader>s.', function() Snacks.picker.recent() end, { desc = '[S]earch Recent Files ("." for repeat)' })
  vim.keymap.set('n', '<leader>sc', function() Snacks.picker.commands() end, { desc = '[S]earch [C]ommands' })
  vim.keymap.set('n', '<leader>sb', function() Snacks.picker.buffers() end, { desc = '[S]earch existing [B]uffers' })

  vim.api.nvim_create_autocmd('LspAttach', {
    group = vim.api.nvim_create_augroup('snacks-lsp-attach', { clear = true }),
    callback = function(event)
      local buf = event.buf

      -- Remove the built-in `gr*` defaults so `gr` does not wait for a second key.
      for _, lhs in ipairs { 'grn', 'gra', 'grr', 'gri', 'grt', 'grx' } do
        pcall(vim.keymap.del, { 'n', 'x' }, lhs)
      end

      local map = function(lhs, fn, desc, mode)
        vim.keymap.set(mode or 'n', lhs, fn, { buffer = buf, desc = 'LSP: ' .. desc })
      end

      map('gd', function() Snacks.picker.lsp_definitions() end, '[G]oto [D]efinition')
      map('gD', function() Snacks.picker.lsp_declarations() end, '[G]oto [D]eclaration')
      map('gr', function() Snacks.picker.lsp_references() end, '[G]oto [R]eferences')
      map('gI', function() Snacks.picker.lsp_implementations() end, '[G]oto [I]mplementation')
      map('gy', function() Snacks.picker.lsp_type_definitions() end, '[G]oto T[y]pe Definition')
      map('gO', function() Snacks.picker.lsp_symbols() end, 'Document Symbols')
      map('gW', function() Snacks.picker.lsp_workspace_symbols() end, 'Workspace Symbols')
      map('<leader>ci', function() Snacks.picker.lsp_incoming_calls() end, '[C]ode [I]ncoming Calls')
      map('<leader>co', function() Snacks.picker.lsp_outgoing_calls() end, '[C]ode [O]utgoing Calls')
      map('<leader>ca', vim.lsp.buf.code_action, '[C]ode [A]ction', { 'n', 'x' })
      map('<leader>cr', vim.lsp.buf.rename, '[C]ode [R]ename')
      map('<leader>cl', vim.lsp.codelens.run, '[C]ode [L]ens Run')
    end,
  })

  vim.keymap.set(
    'n',
    '<leader>/',
    function() Snacks.picker.lines { layout = { preset = 'select', preview = false } } end,
    { desc = '[/] Fuzzily search in current buffer' }
  )

  vim.keymap.set('n', '<leader>s/', function() Snacks.picker.grep_buffers() end, { desc = '[S]earch [/] in Open Files' })

  vim.keymap.set(
    'n',
    '<leader>sn',
    function() Snacks.picker.files { cwd = vim.fn.stdpath 'config', follow = true } end,
    { desc = '[S]earch [N]eovim files' }
  )
end

-- ============================================================
-- SECTION 6: LSP
-- ============================================================
do
  -- Servers are not managed here; install them on $PATH:
  --   brew install ty ruff lua-language-server stylua
  --   rustup component add rust-analyzer

  vim.api.nvim_create_autocmd('LspAttach', {
    group = vim.api.nvim_create_augroup('kickstart-lsp-attach', { clear = true }),
    callback = function(event)
      local map = function(keys, func, desc, mode)
        mode = mode or 'n'
        vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
      end

      -- Built-in defaults (`:help lsp-defaults`): K hover, <C-s> (insert) signature help.
      -- The `gr*` defaults are replaced in the snacks LspAttach callback.

      local function show_subtypes() vim.lsp.buf.typehierarchy 'subtypes' end
      map('<leader>cs', show_subtypes, '[C]ode [S]ubtypes')
      vim.api.nvim_buf_create_user_command(event.buf, 'LspSubtypes', show_subtypes, {
        desc = 'Show subtypes of the type under the cursor',
      })

      local function show_supertypes() vim.lsp.buf.typehierarchy 'supertypes' end
      map('<leader>cS', show_supertypes, '[C]ode [S]upertypes')
      vim.api.nvim_buf_create_user_command(event.buf, 'LspSupertypes', show_supertypes, {
        desc = 'Show supertypes of the type under the cursor',
      })

      local function fix()
          vim.lsp.buf.code_action {
              context = { only = { 'quickfix' } },
              apply = true,
          }
      end
      map('<leader>cf', fix, '[C]ode [F]ix')
      vim.api.nvim_buf_create_user_command(event.buf, 'LspFix', fix, {
        desc = 'Fix an issue at the cursor',
      })

      local function fix_all()
        vim.lsp.buf.code_action {
          context = { only = { 'source.fixAll' } },
          apply = true,
        }
      end
      map('<leader>cF', fix_all, '[C]ode [F]ix All')
      vim.api.nvim_buf_create_user_command(event.buf, 'LspFixAll', fix_all, {
        desc = 'Fix all auto-fixable issues in the current file',
      })

      -- Highlight references to the word under the cursor after `updatetime`; clear on move.
      local client = vim.lsp.get_client_by_id(event.data.client_id)
      if client and client:supports_method('textDocument/documentHighlight', event.buf) then
        local highlight_augroup = vim.api.nvim_create_augroup('kickstart-lsp-highlight', { clear = false })
        vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
          buf = event.buf,
          group = highlight_augroup,
          callback = vim.lsp.buf.document_highlight,
        })

        vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
          buf = event.buf,
          group = highlight_augroup,
          callback = vim.lsp.buf.clear_references,
        })

        vim.api.nvim_create_autocmd('LspDetach', {
          group = vim.api.nvim_create_augroup('kickstart-lsp-detach', { clear = true }),
          callback = function(event2)
            vim.lsp.buf.clear_references()
            vim.api.nvim_clear_autocmds { group = 'kickstart-lsp-highlight', buf = event2.buf }
          end,
        })
      end

      if client and client:supports_method('textDocument/inlayHint', event.buf) then
        map('<leader>th', function() vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = event.buf }) end, '[T]oggle Inlay [H]ints')
      end

      -- Accepting an item with <C-y> applies auto-imports, snippet expansion and commands.
      if client and client:supports_method('textDocument/completion', event.buf) then
        vim.lsp.completion.enable(true, client.id, event.buf)
      end
    end,
  })

  ---@type table<string, vim.lsp.Config>
  local servers = {
    ty = {},
    ruff = {
      -- ty provides hover; avoid a second hover response from ruff
      on_attach = function(client) client.server_capabilities.hoverProvider = false end,
    },
    rust_analyzer = {},
    stylua = {},
    lua_ls = {
      on_init = function(client)
        client.server_capabilities.documentFormattingProvider = false -- formatting is done by stylua

        if client.workspace_folders then
          local path = client.workspace_folders[1].name
          if path ~= vim.fn.stdpath 'config' and (vim.uv.fs_stat(path .. '/.luarc.json') or vim.uv.fs_stat(path .. '/.luarc.jsonc')) then return end
        end

        local current_settings = client.config.settings --[[@as lspconfig.settings.lua_ls]]
        client.config.settings.Lua = vim.tbl_deep_extend('force', current_settings.Lua, {
          runtime = {
            version = 'LuaJIT',
            path = { 'lua/?.lua', 'lua/?/init.lua' },
          },
          workspace = {
            checkThirdParty = false,
            -- Slow; see https://github.com/neovim/nvim-lspconfig/issues/3189
            library = vim.api.nvim_get_runtime_file('', true),
          },
        })
      end,
      ---@type lspconfig.settings.lua_ls
      settings = {
        Lua = {
          format = { enable = false },
        },
      },
    },
  }

  -- nvim-lspconfig only provides server definitions (cmd, filetypes, root markers) in `lsp/*.lua`
  vim.pack.add { gh 'neovim/nvim-lspconfig' }

  for name, server in pairs(servers) do
    vim.lsp.config(name, server)
    vim.lsp.enable(name)
  end
end

-- ============================================================
-- SECTION 7: FORMATTING
-- ============================================================
do
  vim.keymap.set({ 'n', 'v' }, '<leader>f', function() vim.lsp.buf.format { async = true } end, { desc = '[F]ormat buffer' })
end

-- ============================================================
-- SECTION 8: AUTOCOMPLETE
-- ============================================================
do
  -- Completion menu opens only on <C-Space>. Sources: o = 'omnifunc' (LSP),
  -- . = current buffer, w = other windows. <C-n>/<C-p> select, <C-y> accept,
  -- <C-e> dismiss. LSP snippets expand via `vim.snippet`: <Tab>/<S-Tab> jump.
  vim.o.autocomplete = false
  vim.o.complete = 'o,.,w'
  vim.o.completeopt = 'menuone,noselect,popup,fuzzy'
  vim.keymap.set('i', '<C-Space>', '<C-n>', { desc = 'Trigger completion' })
end

-- ============================================================
-- SECTION 9: TREESITTER
-- ============================================================
do
  vim.pack.add { { src = gh 'nvim-treesitter/nvim-treesitter', version = 'main' } }

  -- c, diff, lua, markdown, markdown_inline, query, vim, vimdoc are bundled with Neovim
  local parsers = { 'bash', 'html', 'luadoc', 'python' }
  require('nvim-treesitter').install(parsers)

  ---@param buf integer
  ---@param language string
  local function treesitter_try_attach(buf, language)
    -- The buffer may be gone by the time an async install completes.
    if not vim.api.nvim_buf_is_valid(buf) then return end
    if not vim.treesitter.language.add(language) then return end

    vim.treesitter.start(buf, language)

    -- Treesitter folds:
    -- vim.wo.foldexpr = 'v:lua.vim.treesitter.foldexpr()'
    -- vim.wo.foldmethod = 'expr'

    -- Without an indent query, keep Vim's built-in indentexpr.
    local has_indent_query = vim.treesitter.query.get(language, 'indents') ~= nil
    if has_indent_query then vim.bo.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()" end
  end

  local available_parsers = require('nvim-treesitter').get_available()
  vim.api.nvim_create_autocmd('FileType', {
    callback = function(args)
      local buf, filetype = args.buf, args.match

      local language = vim.treesitter.language.get_lang(filetype)
      if not language then return end

      local installed_parsers = require('nvim-treesitter').get_installed 'parsers'

      if vim.tbl_contains(installed_parsers, language) then
        treesitter_try_attach(buf, language)
      elseif vim.tbl_contains(available_parsers, language) then
        require('nvim-treesitter').install(language):await(function() treesitter_try_attach(buf, language) end)
      else
        -- The parser may exist outside `nvim-treesitter`.
        treesitter_try_attach(buf, language)
      end
    end,
  })
end

-- vim: ts=2 sts=2 sw=2 et
