---@mod kitty-scrollback.windows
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

-- copied from https://github.com/folke/lazy.nvim/blob/dac844ed617dda4f9ec85eb88e9629ad2add5e05/lua/lazy/view/float.lua#L70
M.size = function(max, value)
  return value > 1 and math.min(value, max) or math.floor(max * value)
end

M.show_status_window = function()
  if opts.status_window.enabled then
    local kitty_icon = opts.status_window.icons.kitty
    local love_icon = opts.status_window.icons.heart
    local nvim_icon = opts.status_window.icons.nvim
    local width = 9
    if opts.status_window.style_simple then
      kitty_icon = 'kitty-scrollback.nvim'
      love_icon = ''
      nvim_icon = ''
      width = 25
    end
    local popup_bufid = vim.api.nvim_create_buf(false, true)
    local winopts = function()
      return {
        relative = 'editor',
        zindex = 39,
        style = 'minimal',
        focusable = false,
        width = M.size(p.orig_columns or vim.o.columns, width),
        height = 1,
        row = 0,
        col = vim.o.columns,
        border = 'none',
      }
    end
    vim.api.nvim_set_option_value('swapfile', false, { buf = popup_bufid })
    local popup_winid = vim.api.nvim_open_win(
      popup_bufid,
      false,
      vim.tbl_deep_extend('force', winopts(), {
        noautocmd = true,
      })
    )
    vim.api.nvim_set_option_value(
      'winhighlight',
      'NormalFloat:KittyScrollbackNvimStatusWinNormal',
      {
        win = popup_winid,
        scope = 'local',
      }
    )
    local count = 0
    local spinner = { '⠋', '⠙', '⠹', '⠸', '⠼', '⠴', '✔' }
    if opts.status_window.style_simple then
      spinner = { '-', '-', '\\', '\\', '|', '|', '*' }
    end
    vim.fn.timer_start(
      80,
      function(status_window_timer) ---@diagnostic disable-line: redundant-parameter
        count = count + 1
        local spinner_icon = count > #spinner and spinner[#spinner] or spinner[count]
        local fmt_msg = ' '
          .. spinner_icon
          .. ' '
          .. kitty_icon
          .. ' '
          .. love_icon
          .. ' '
          .. nvim_icon
          .. ' '
        vim.defer_fn(function()
          if spinner_icon == '' then
            vim.fn.timer_stop(status_window_timer)
            fmt_msg = ' ' .. kitty_icon .. ' ' .. love_icon .. ' ' .. nvim_icon .. ' '
            local ok, _ = pcall(vim.api.nvim_win_get_config, popup_winid)
            if ok then
              vim.schedule(function()
                pcall(
                  vim.api.nvim_win_set_config,
                  popup_winid,
                  vim.tbl_deep_extend('force', winopts(), {
                    width = M.size(p.orig_columns or vim.o.columns, winopts().width - 2),
                  })
                )
              end)
            end
          end
          vim.api.nvim_buf_set_lines(popup_bufid, 0, -1, false, {})
          vim.api.nvim_buf_set_lines(popup_bufid, 0, -1, false, {
            fmt_msg,
          })

          local nid = vim.api.nvim_create_namespace('scrollbacknvim')
          local startcol = 0
          local endcol = 0
          if spinner_icon ~= '' then
            endcol = #spinner_icon + 2
            vim.api.nvim_buf_set_extmark(popup_bufid, nid, 0, startcol, {
              hl_group = count >= #spinner and 'KittyScrollbackNvimStatusWinReadyIcon'
                or 'KittyScrollbackNvimStatusWinSpinnerIcon',
              end_col = endcol,
            })
          end
          if not opts.status_window.style_simple then
            startcol = endcol
            endcol = endcol + #kitty_icon + 1
            vim.api.nvim_buf_set_extmark(popup_bufid, nid, 0, startcol, {
              hl_group = 'KittyScrollbackNvimStatusWinKittyIcon',
              end_col = endcol,
            })
            startcol = endcol
            endcol = endcol + #love_icon + 1
            vim.api.nvim_buf_set_extmark(popup_bufid, nid, 0, startcol, {
              hl_group = 'KittyScrollbackNvimStatusWinHeartIcon',
              end_col = endcol,
            })
            startcol = endcol
            endcol = #fmt_msg
            vim.api.nvim_buf_set_extmark(popup_bufid, nid, 0, startcol, {
              hl_group = 'KittyScrollbackNvimStatusWinNvimIcon',
              end_col = endcol,
            })
          end
          if opts.status_window.autoclose then
            if count > #spinner then
              vim.fn.timer_start(
                60,
                function(close_window_timer) ---@diagnostic disable-line: redundant-parameter
                  local ok, current_winopts = pcall(vim.api.nvim_win_get_config, popup_winid)
                  if not ok then
                    vim.fn.timer_stop(close_window_timer)
                    vim.fn.timer_stop(status_window_timer)
                    return
                  end
                  if current_winopts.width > 2 then
                    ok, _ = pcall(
                      vim.api.nvim_win_set_config,
                      popup_winid,
                      vim.tbl_deep_extend('force', winopts(), {
                        width = M.size(p.orig_columns or vim.o.columns, current_winopts.width - 1),
                      })
                    )
                    if not ok then
                      vim.fn.timer_stop(close_window_timer)
                      vim.fn.timer_stop(status_window_timer)
                      return
                    end
                  else
                    pcall(vim.api.nvim_win_close, popup_winid, true)
                    vim.fn.timer_stop(close_window_timer)
                    vim.fn.timer_stop(status_window_timer)
                  end
                end,
                {
                  ['repeat'] = -1,
                }
              )
            end
          else
            if count > #spinner then
              local hl_def = vim.api.nvim_get_hl(0, {
                name = 'KittyScrollbackNvimStatusWinReadyIcon',
                link = false,
              })
              hl_def = next(hl_def) and hl_def or {} -- nvim_get_hl can return vim.empty_dict() so convert to lua table
              local fg_dec = hl_def.fg or 16777215 -- default to #ffffff
              local fg_hex = string.format('#%06x', fg_dec)
              local darken_hex = ksb_util.darken(fg_hex, 0.7)
              vim.api.nvim_set_hl(0, 'KittyScrollbackNvimStatusWinReadyIcon', {
                fg = darken_hex,
              })
              if count > #spinner + (#spinner / 2) then
                spinner[#spinner] = ''
              end
            end
          end
        end, count > #spinner and 200 or 0)
      end,
      {
        ['repeat'] = -1,
      }
    )
    vim.api.nvim_create_autocmd('WinResized', {
      group = vim.api.nvim_create_augroup(
        'KittyScrollBackNvimStatusWindowResized',
        { clear = true }
      ),
      callback = function()
        p.orig_columns = vim.o.columns
        local ok, current_winopts = pcall(vim.api.nvim_win_get_config, popup_winid)
        if not ok then
          return true
        end
        ok, _ = pcall(
          vim.api.nvim_win_set_config,
          popup_winid,
          vim.tbl_deep_extend('force', winopts(), {
            width = M.size(vim.o.columns, current_winopts.width),
          })
        )
        return not ok
      end,
    })
  end
end

return M
