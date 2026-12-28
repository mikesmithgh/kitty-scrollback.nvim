---@mod kitty-scrollback.autocommands
local ksb_hl = require('kitty-scrollback.highlights')
local ksb_kitty_cmds = require('kitty-scrollback.kitty_commands')
local ksb_util = require('kitty-scrollback.util')

local M = {}

---@type KsbPrivate
local p
---@type KsbOpts
local opts ---@diagnostic disable-line: unused-local

M.setup = function(private, options)
  p = private
  opts = options ---@diagnostic disable-line: unused-local
end

M.load_autocmds = function()
  M.disable_term_close_autocmd()
  M.set_term_enter_autocmd(p.bufid)
  M.set_yank_post_autocmd()
  M.set_error_buffer_enter_autocmd()
  M.set_colorscheme_autocmd()
end

M.disable_term_close_autocmd = function()
  -- The autocmd nvim.terminal TermClose is responsible for displaying the [Process exited] message
  -- See https://github.com/neovim/neovim/discussions/38315
  vim.api.nvim_clear_autocmds({ group = 'nvim.terminal', event = 'TermClose' })
end

M.set_error_buffer_enter_autocmd = function()
  vim.api.nvim_create_autocmd({ 'BufEnter' }, {
    group = vim.api.nvim_create_augroup(
      'KittyScrollBackNvimScrollbackBufEnterError',
      { clear = true }
    ),
    pattern = { '*.ksb_errorbuf' },
    callback = function()
      ksb_kitty_cmds.close_kitty_loading_window(true)
    end,
  })
end

---Entering terminal mode in the scrollback buffer (e.g., i or a) is a no-op
---The terminal job has already exited, so terminal mode is exited immediately. Neovim moves the
---cursor to the terminal cursor before TermEnter and again before TermLeave, so restore the last
---Normal mode view in TermLeave. Nothing is redrawn in between, so the cursor does not visibly move.
---A cursor movement in the same command as startinsert (e.g., :30 | startinsert) is not preserved
---because CursorMoved does not trigger before TermEnter.
M.set_term_enter_autocmd = function(bufid)
  local group = vim.api.nvim_create_augroup('KittyScrollBackNvimTermEnter', { clear = true })
  local views = {} -- last Normal mode view of each window displaying the scrollback buffer
  local last_view -- most recent of views, for windows that do not have a saved view yet
  local pending_view

  local function save_view()
    if
      vim.api.nvim_get_current_buf() == bufid
      and vim.api.nvim_get_mode().mode:sub(1, 1) == 'n'
    then
      last_view = vim.fn.winsaveview()
      views[vim.api.nvim_get_current_win()] = last_view
    end
  end

  -- CursorMoved has not triggered yet if terminal mode is entered as soon as a window is entered
  -- (e.g., autocmd WinEnter term://* startinsert), so also save the view on WinEnter
  vim.api.nvim_create_autocmd({ 'CursorMoved', 'WinScrolled', 'WinEnter' }, {
    group = group,
    callback = save_view,
  })
  -- Leaving Visual or Select mode does not trigger CursorMoved if the cursor stays in place
  vim.api.nvim_create_autocmd({ 'ModeChanged' }, {
    group = group,
    pattern = '[vV\22sS\19]*:n*',
    callback = save_view,
  })
  vim.api.nvim_create_autocmd({ 'TermEnter' }, {
    group = group,
    buffer = bufid,
    callback = function()
      -- the cursor has already moved to the terminal cursor, use the view saved before TermEnter
      pending_view = views[vim.api.nvim_get_current_win()] or last_view
      vim.cmd.stopinsert()
    end,
  })
  vim.api.nvim_create_autocmd({ 'TermLeave' }, {
    group = group,
    buffer = bufid,
    callback = function()
      if pending_view then
        vim.fn.winrestview(pending_view)
        pending_view = nil
      end
    end,
  })
  vim.api.nvim_create_autocmd({ 'WinClosed' }, {
    group = group,
    callback = function(e)
      views[tonumber(e.match)] = nil
    end,
  })
end

M.set_colorscheme_autocmd = function()
  vim.api.nvim_create_autocmd({ 'ColorScheme' }, {
    group = vim.api.nvim_create_augroup('KittyScrollBackNvimColorscheme', { clear = true }),
    callback = ksb_hl.set_highlights,
  })
end

M.set_yank_post_autocmd = function()
  vim.api.nvim_create_autocmd({ 'TextYankPost' }, {
    group = vim.api.nvim_create_augroup('KittyScrollBackNvimTextYankPost', { clear = true }),
    pattern = '*',
    callback = function()
      local yankevent = vim.v.event
      if yankevent.operator ~= 'y' then
        return
      end

      if yankevent.regname == '+' then
        if vim.fn.has('clipboard') == 1 then
          -- Contents should be copied to clipboard, return to Kitty
          local clipboard_tool = vim.api.nvim_call_function('provider#clipboard#Executable', {})
          local defer_ms = 0
          if clipboard_tool == 'xclip' then
            -- The xclip child process was not spawning quick enough in the TextYankPost autocommand, resulting
            -- in content not being copied to the clipboard so add a delay
            -- see issue https://github.com/astrand/xclip/issues/38#ref-commit-b042f6d
            defer_ms = 200
          end
          if opts.close_after_yank then
            vim.defer_fn(function()
              ksb_util.quitall()
            end, defer_ms)
          end
        else
          vim.schedule(function()
            local prompt_msg =
              'kitty-scrollback.nvim: Error, failed to find clipboard tool. See :help clipboard-tool'
            vim.cmd.execute([['silent noautocmd keepalt edit ]] .. vim.o.helpfile .. [[']]) -- logic from :help help-curwin
            vim.o.conceallevel = 2
            vim.o.concealcursor = 'n'
            vim.api.nvim_set_option_value(
              'buftype',
              'help',
              { buf = vim.api.nvim_get_current_buf() }
            )
            vim.api.nvim_set_option_value(
              'filetype',
              'help',
              { buf = vim.api.nvim_get_current_buf() }
            )
            vim.cmd.help('clipboard-tool')
            ksb_util.restore_and_redraw()
            local response = vim.fn.confirm(prompt_msg, '&Quit\n&Continue')
            if response ~= 2 then
              ksb_util.quitall()
            end
          end)
        end
      end
    end,
  })
end

return M
