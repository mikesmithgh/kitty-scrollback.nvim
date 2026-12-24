vim.opt.runtimepath:append(
  vim.fn.fnamemodify(vim.env.HOME .. '/gitrepos/kitty-scrollback.nvim', ':p') -- local setup
)

if vim.env.GITHUB_ACTIONS == 'true' then
  vim.opt.runtimepath:append(vim.fn.fnamemodify(vim.env.GITHUB_WORKSPACE, ':p'))
end

vim.opt.runtimepath:append(vim.fn.fnamemodify(
  vim.fn.stdpath('data') .. '/site/pack/mikesmithgh/start/kitty-scrollback.nvim', -- pack setup
  ':p'
))
vim.opt.runtimepath:append(vim.fn.fnamemodify(
  vim.fn.stdpath('data') .. '/lazy/kitty-scrollback.nvim', -- lazy.nvim
  ':p'
))

require('kitty-scrollback').setup({
  --- Example configuration invoking callbacks with delays and prints timestamps
  --- Includes after_setup, after_launch, and after_ready callback functions
  --- and prints kitty_data and options that are passed to after_ready function
  --- This example is not practical and only for demonstration purposes
  ---@return KsbCallbacks
  ksb_example_callbacks = function()
    local msg = {}
    return {
      callbacks = {
        after_setup = function()
          vim.defer_fn(function()
            table.insert(
              msg,
              '# kitty-scrollback after_setup callback triggered @ ' .. vim.fn.strftime('%c')
            )
          end, 1000)
        end,
        after_launch = function()
          vim.defer_fn(function()
            table.insert(
              msg,
              '# kitty-scrollback after_launch callback triggered @ ' .. vim.fn.strftime('%c')
            )
          end, 2000)
        end,
        after_ready = function(kitty_data, opts)
          vim.defer_fn(function()
            table.insert(
              msg,
              '# kitty-scrollback after_ready callback triggered @ ' .. vim.fn.strftime('%c')
            )
            table.insert(msg, '# kitty_data:')
            table.insert(msg, '# ' .. vim.fn.json_encode(kitty_data))
            table.insert(msg, '# opts:')
            table.insert(msg, '# ' .. vim.fn.json_encode(vim.inspect(opts)))
            vim.cmd.new() -- open a scratch window, the scrollback buffer is not modifiable
            vim.api.nvim_buf_set_lines(0, 0, -1, false, msg)
          end, 3000)
        end,
      },
    }
  end,
  ksb_example_get_text_screen = {
    kitty_get_text = {
      extent = 'screen',
      ansi = true,
    },
  },
  ksb_example_restore_opts = function()
    vim.o.termguicolors = true
    vim.o.number = true
    return {
      restore_options = true,
    }
  end,
  ksb_example_status_win_disabled = {
    status_window = {
      enabled = false,
    },
  },
  ksb_example_status_win_show_timer = {
    status_window = {
      show_timer = true,
    },
    callbacks = {
      after_setup = function()
        vim.loop.sleep(8000)
      end,
    },
  },
  ksb_example_scrollback_tempfile = {
    scrollback_tempfile = true,
  },
})
