local palette
Config.now(function()
  vim.pack.add({'https://github.com/catppuccin/nvim'})

  require('catppuccin').setup({
    transparent_background = true,
    term_colors = true,
    custom_highlights = function(colors)
      return {
        Normal = vim.g.neovide and { bg = colors.base },
        LineNr = { fg = colors.lavender, style = { "bold" } },
        LineNrAbove = { fg = colors.surface1 },
        LineNrBelow = { fg = colors.surface1 },
      }
    end
  })

  vim.cmd.colorscheme('catppuccin-mocha')
  palette = require('catppuccin.palettes').get_palette('mocha')
end)

Config.now(function()
  require('mini.misc').setup({})
  MiniMisc.setup_restore_cursor()
end)

Config.later(function()
  require('mini.move').setup({})
  require('mini.pairs').setup({})
  require('mini.splitjoin').setup({})
  require('mini.surround').setup({})

  require('mini.ai').setup({
    custom_textobjects = {
      g = function()
        local from = { line = 1, col = 1 }
        local to = {
          line = vim.fn.line('$'),
          col = math.max(vim.fn.getline('$'):len(), 1)
        }
        return { from = from, to = to }
      end
    }
  })

  require('mini.bufremove').setup({})
  vim.keymap.set({ 'n', 'v' }, '<leader>bd', function() MiniBufremove.delete() end)
  vim.keymap.set({ 'n', 'v' }, '<leader>bD', '<Cmd>bd<CR>')
  vim.keymap.set({ 'n', 'v' }, '<leader>bw', function() MiniBufremove.wipeout() end)
  vim.keymap.set({ 'n', 'v' }, '<leader>bW', '<Cmd>bw<CR>')

  require('mini.keymap').setup({})
  MiniKeymap.map_multistep('i', '<Tab>', { 'jump_after_close' })
  MiniKeymap.map_multistep('i', '<S-Tab>', { 'jump_before_open' })
  MiniKeymap.map_multistep('i', '<CR>', { 'minipairs_cr' })
  MiniKeymap.map_multistep('i', '<S-CR>', { 'blink_accept' })
  MiniKeymap.map_multistep('i', '<BS>', { 'minipairs_bs' })
end)

Config.later(function()
  vim.pack.add({'https://github.com/sh1Nome/mini-pick-preview.nvim'})

  -- Helpers
  local function choose_all()
    local mappings = MiniPick.get_picker_opts().mappings
    vim.api.nvim_input(mappings.mark_all .. mappings.choose_marked)
  end
  local function map_delete(config)
    return {
      char = '<C-d>',
      func = function()
        local items = MiniPick.get_picker_items()
        local matches = MiniPick.get_picker_matches()

        for i, item in ipairs(items) do
          if config.eq(item, matches.current) then
            if config.delete(item) then
              table.remove(items, i)
              break
            else
              return
            end
          end
        end

        MiniPick.set_picker_items(items)
        MiniPick.refresh()
        if #items > 0 then
          MiniPick.set_picker_match_inds({ math.min(matches.current_ind, #items) }, 'current')
        end
      end
    }
  end

  -- Open a picker of buffers with delete mappings
  local function pick_buffer()
    local cwd = vim.fn.getcwd()
    local bufs = {}
    for _, buf in ipairs(vim.fn.getbufinfo({ buflisted = 1 })) do
      local name = vim.fs.relpath(cwd, buf.name) or buf.name
      table.insert(bufs, { text = name, bufnr = buf.bufnr, _lastused = buf.lastused })
    end

    table.sort(bufs, function(a, b) return a._lastused > b._lastused end)

    MiniPick.start({
      source = {
        name = 'Buffers',
        items = bufs,
        show = function(buf_id, items, query)
          return MiniPick.default_show(buf_id, items, query, { show_icons = true })
        end,
      },
      mappings = {
        -- For some reason this is sensitive to which name I use????
        -- ex. del and test work, delete and delete_buffer don't
        del = map_delete({
          eq = function(buf1, buf2)
            return buf1.bufnr == buf2.bufnr
          end,
          delete = function(buf)
            return MiniBufremove.delete(buf.bufnr)
          end,
        })
      },
    })
  end

  -- Open a picker of sessions with delete mappings
  local AutoSession = require('auto-session')
  local ASLib = require('auto-session.lib')
  local function pick_sessions()
    local sessions = ASLib.get_session_list(AutoSession.get_root_dir())
    for _, session in ipairs(sessions) do
      session.text = session.display_name
    end

    MiniPick.start({
      source = {
        name = 'Session',
        items = sessions,
        choose = function(session)
          AutoSession.autosave_and_restore(session.session_name)
        end,
        preview = function(buf_id, item)
          local lines = vim.split(vim.inspect(item), '\n')
          vim.api.nvim_buf_set_lines(buf_id, 0, -1, false, lines)
        end,
      },
      mappings = {
        delete_session = map_delete({
          eq = function(session1, session2)
            return session1.path == session2.path
          end,
          delete = function(session)
            return AutoSession.delete_session_file(session.path, session.display_name)
          end,
        })
      }
    })
  end

  -- Define mini.pick's actual config
  require('mini.pick').setup({
    window = { config = function()
      local width = vim.o.columns < 90 and vim.o.columns or math.min(math.floor(vim.o.columns / 2), 80)
      return { width = width }
    end },
    mappings = {
      choose_all = { char = '<C-q>', func = choose_all },
    },
  })
  require('mini.extra').setup({})
  require('mini-pick-preview').setup({})

  vim.keymap.set('n', '<leader>fb', pick_buffer)
  vim.keymap.set('n', '<leader>fB', '<Cmd>Pick git_branches<CR>')
  vim.keymap.set('n', '<leader>fc', '<Cmd>Pick git_commits<CR>')
  vim.keymap.set('n', '<leader>fd', '<Cmd>Pick diagnostic<CR>')
  vim.keymap.set('n', '<leader>ff', '<Cmd>Pick files<CR>')
  vim.keymap.set('n', '<leader>fg', '<Cmd>Pick grep_live<CR>')
  vim.keymap.set('n', '<leader>fk', '<Cmd>Pick keymaps<CR>')
  vim.keymap.set('n', '<leader>flr', '<Cmd>Pick lsp scope="references"<CR>')
  vim.keymap.set('n', '<leader>fli', '<Cmd>Pick lsp scope="implementation"<CR>')
  vim.keymap.set('n', '<leader>fls', '<Cmd>Pick lsp scope="workspace_symbol_live"<CR>')
  vim.keymap.set('n', '<leader>fr', '<Cmd>Pick resume<CR>')
  vim.keymap.set('n', '<leader>fs', pick_sessions)
end)

Config.later(function()
  vim.pack.add({
    'https://github.com/nvim-tree/nvim-web-devicons',
    'https://github.com/nvim-lualine/lualine.nvim',
  })

  require('lualine').setup({
    options = {
      component_separators = { left = '', right = ''},
      section_separators = { left = '', right = ''},
    },
    sections = {
      lualine_a = { { 'mode', separator = { left = '' } } },
      lualine_b = { 'branch', 'diff', 'diagnostics' },
      lualine_c = { { 'filename', symbols = { modified = '•︎' } } },
      lualine_x = { { 'lsp_status', symbols = { done = '✔' } } },
      lualine_y = { { 'filetype', padding = { left = 0, right = 1 } } },
      lualine_z = {
        { 'progress', separator = '', padding = 0 },
        { 'location', separator = { right = '' }, padding = 0 },
      }
    },
  })
end)

Config.later(function()
  vim.pack.add({'https://github.com/neovim/nvim-lspconfig'})
  require('lsps')
end)

Config.later(function()
  vim.pack.add({
    'https://github.com/saghen/blink.lib',
    'https://github.com/saghen/blink.cmp',
  })

  local cmp = require('blink.cmp')
  cmp.build():pwait()
  cmp.setup({
    cmdline = {
      keymap = { preset = 'inherit' },
      completion = { menu = { auto_show = true } },
    },
    completion = {
      trigger = { show_on_insert = true },
    },
  })
  vim.keymap.set('i', '<C-Space>', cmp.show)
end)

Config.later(function()
  vim.pack.add({
    'https://github.com/saghen/blink.lib',
    'https://github.com/saghen/blink.indent',
  })

  require('blink.indent').setup({
    static = {
      enabled = vim.env.TERM ~= 'linux' or vim.g.neovide ~= nil
    },
    scope = {
      char = (vim.env.TERM == 'linux' and !vim.g.neovide) and '|' or '▎'
    },
  })
end)

Config.later(function()
  vim.pack.add({
    'https://github.com/nvim-lua/plenary.nvim',
    'https://github.com/mikavilpas/yazi.nvim',
  })

  require("yazi").setup({})
  vim.keymap.set("n", "<leader>e", function() require("yazi").yazi() end)
end)

Config.later(function()
  if vim.g.neovide then
    return
  end

  vim.pack.add({'https://github.com/3rd/image.nvim'})

  require('image').setup({
    processor = "magick_cli",
  })
end)

Config.later(function()
  vim.pack.add({'https://github.com/folke/flash.nvim'})
  require('flash').setup({})

  vim.keymap.set({'n', 'x', 'o'}, '<leader>s', function() require("flash").jump() end)
  vim.keymap.set({'n', 'x', 'o'}, '<leader>S', function() require("flash").treesitter() end)
  -- vim.keymap.set('c', '<C-s>', function() require("flash").toggle() end)
  vim.keymap.set('o', 'r', function() require("flash").remote() end)
  vim.keymap.set({'o', 'x'}, 'R', function() require("flash").treesitter_search() end)
end)

Config.later(function()
  Config.build('fff', { 'install', 'update', }, function(data)
    if not data.active then
      vim.cmd.packadd('fff')
    end
    require('fff.download').download_or_build_binary()
  end)

  vim.pack.add({'https://github.com/dmtrKovalenko/fff'})

  vim.g.fff = {
    lazy_sync = true,
    debug = { enabled = true, show_scores = true },
  }

  vim.keymap.set('n', '<leader>wf', function() require('fff').find_files() end)
end)

Config.on_event('ModeChanged~*:[vV\22]', function()
  vim.pack.add({'https://github.com/mcauley-penney/visual-whitespace.nvim'})

  require('visual-whitespace').setup({
    vim.api.nvim_set_hl(0, "VisualNonText", { fg = palette.subtext0, bg = palette.surface1 })
  })
end)

Config.later(function()
  vim.pack.add({'https://github.com/rachartier/tiny-glimmer.nvim'})

  require("tiny-glimmer").setup({
    overwrite = {
      paste = {
        default_animation = 'fade',
      },
      search = {
        enabled = true,
      },
      undo = {
        enabled = true,
      },
      redo = {
        enabled = true,
      },
    },
    animations = {
      fade = { to_color = palette.base }
    },
  })
end)

Config.later(function()
  vim.pack.add({'https://github.com/lewis6991/gitsigns.nvim'})

  require('gitsigns').setup({})
  vim.keymap.set('n', '<leader>gb', '<Cmd>Gitsigns blame_line<CR>')
  vim.keymap.set('n', '<leader>gB', '<Cmd>Gitsigns blame<CR>')
  vim.keymap.set('n', '<leader>ghh', '<Cmd>Gitsigns preview_hunk<CR>')
  vim.keymap.set('n', '<leader>ghr', '<Cmd>Gitsigns reset_hunk<CR>')
  vim.keymap.set('n', '<leader>ghs', '<Cmd>Gitsigns stage_hunk<CR>')
end)

Config.now(function()
  vim.pack.add({'https://github.com/luukvbaal/statuscol.nvim'})

  local builtin = require('statuscol.builtin')

  local segments = {
    {
      sign = {
        text = { '.*' },
        maxwidth = Config.is_termux and 1 or 2,
        align = 'right',
      },
      click = 'v:lua.ScSa',
    },
    {
      text = { builtin.lnumfunc, ' ' },
      condition = { true, builtin.not_empty },
      click = 'v:lua.ScLa',
    },
  }

  if not Config.is_termux then
    table.insert(segments, 1, {
      text = { builtin.foldfunc },
      click = 'v:lua.ScFa',
    })
  end

  require('statuscol').setup({
    segments = segments,
  })
end)

Config.now(function()
  Config.build('nvim-treesitter', { 'install', 'update', }, function(data)
    if not data.active then
      vim.cmd.packadd('nvim-treesitter')
    end
    vim.cmd('TSUpdate')
  end)

  vim.pack.add({'https://github.com/nvim-treesitter/nvim-treesitter'})

  require('nvim-treesitter').install({
    'bash',
    'c',
    'cmake',
    'cpp',
    'css',
    'fish',
    'html',
    'java',
    'javascript',
    'json',
    'liquid',
    'lua',
    'markdown',
    'nix',
    'python',
    'qmljs',
    'toml',
    'tsx',
    'typescript',
    'rust',
    'yaml',
  })

  vim.api.nvim_create_autocmd('FileType', {
    callback = function(args)
      local lang = vim.treesitter.language.get_lang(args.match)

      if not lang then
        return
      end

      if not vim.treesitter.language.add(lang) then
        return
      end

      if vim.treesitter.query.get(lang, 'indents') then
        vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
      end
    end,
  })
end)

Config.now(function()
  vim.pack.add({'https://github.com/rmagatti/auto-session'})

  vim.o.sessionoptions = "blank,buffers,curdir,help,tabpages,winsize,winpos,terminal,localoptions"
  require('auto-session').setup({
    bypass_save_filetypes = { 'toggleterm' },
    close_filetypes_on_save = { 'toggleterm' },
    auto_create = function()
      return vim.fn.argc() > 0
    end,
  })
end)

Config.now(function()
  vim.pack.add({'https://github.com/stevearc/oil.nvim'})

  local oil = require('oil')
  oil.setup({
    delete_to_trash = true,
    view_options = {
      show_hidden = true,
    },
    float = {
      preview_split = 'right',
    },
  })
  vim.keymap.set({ 'n', 'v' }, '<leader>o', function()
    oil.toggle_float(nil, { preview = {} })
  end)
end)

Config.later(function()
  vim.pack.add({'https://github.com/akinsho/toggleterm.nvim'})

  require('toggleterm').setup({
    shade_terminals = false,
    on_open = function(term)
      vim.opt_local.winfixbuf = true
    end,
  })
  vim.keymap.set('n', '<leader>t', '<Cmd>ToggleTerm<CR>')
  vim.keymap.set('n', '<leader>T', '<Cmd>TermNew<CR>')
end)

Config.later(function()
  vim.pack.add({'https://github.com/NeogitOrg/neogit'})

  require('neogit')
  vim.keymap.set('n', '<leader>gg', '<Cmd>Neogit<CR>')
end)

Config.later(function()
  vim.pack.add({'https://github.com/windwp/nvim-ts-autotag'})

  require('nvim-ts-autotag').setup({})
end)

Config.on_event("User~KittyScrollbackLaunch", function()
  vim.pack.add({'https://github.com/mikesmithgh/kitty-scrollback.nvim'})

  require('kitty-scrollback').setup({})
end)

Config.later(function()
  vim.pack.add({'https://github.com/rachartier/tiny-inline-diagnostic.nvim'})

  require("tiny-inline-diagnostic").setup({
    transparent_cursorline = true,
    transparent_bg = true,
    options = {
      multilines = {
        enabled = true,
        always_show = true,
        severity = { vim.diagnostic.severity.ERROR },
      },
    },
  })
end)

Config.later(function()
  vim.pack.add({'https://github.com/NMAC427/guess-indent.nvim'})

  require('guess-indent').setup({})
end)

Config.later(function()
  vim.pack.add({'https://github.com/svban/YankAssassin.nvim'})

  require('YankAssassin').setup({
    auto_normal = true,
    auto_visual = true,
  })
end)

