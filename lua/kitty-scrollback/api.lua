---@mod kitty-scrollback.api
local ksb_kitty_cmds = require('kitty-scrollback.kitty_commands')
local ksb_util = require('kitty-scrollback.util')

---@type KsbPrivate
local p

---@type KsbOpts
local opts ---@diagnostic disable-line: unused-local

local M = {}

M.setup = function(private, options)
  p = private
  opts = options ---@diagnostic disable-line: unused-local
end

---Attempt to force quit Neovim. How do you exit vim? Why would you exit vim?
M.quit_all = function()
  ksb_util.quitall()
end

---If the current buffer is the scrollback buffer, then quitall
---Otherwise, no operation
M.close_or_quit_all = function()
  if vim.api.nvim_get_current_buf() == p.bufid then
    M.quit_all()
  end
end

M.paste_visual_command = function()
  local visual_selection_lines = ksb_util.clear_yank_autocommand_and_get_visual_selection()
  ksb_kitty_cmds.send_lines_to_kitty_and_quit(visual_selection_lines, false)
end

M.execute_visual_command = function()
  local visual_selection_lines = ksb_util.clear_yank_autocommand_and_get_visual_selection()
  ksb_kitty_cmds.send_lines_to_kitty_and_quit(visual_selection_lines, true)
end

---@alias KsbGenKittenModes string | 'maps' | 'commands'

---Generate Kitten commands used as reference for configuring `kitty.conf`
---@param generate_modes table<KsbGenKittenModes>|nil
M.generate_kittens = function(generate_modes)
  generate_modes = (generate_modes and next(generate_modes)) and generate_modes or { 'maps' }
  local target_gen_modes = {}
  for _, gen_mode in pairs(generate_modes) do
    target_gen_modes[gen_mode] = true
  end

  local kitty_scrollback_kitten = vim.fn.fnamemodify(
    vim.api.nvim_get_runtime_file('python/kitty_scrollback_nvim.py', false)[1],
    ':p'
  )

  local action_alias = 'kitty_scrollback_nvim'
  local alias_config_quoted = ([[action_alias %s kitten '%s']]):format(
    action_alias,
    kitty_scrollback_kitten
  )
  local alias_config = {
    '# kitty-scrollback.nvim Kitten alias',
    alias_config_quoted,
    '',
  }

  local builtin_map_configs = {
    '# Browse scrollback buffer in nvim',
    'map kitty_mod+h ' .. action_alias,
    '# Browse output of the last shell command in nvim',
    'map kitty_mod+g ' .. action_alias .. ' --config ksb_builtin_last_cmd_output',
    '# Show clicked command output in nvim',
    'mouse_map ctrl+shift+right press ungrabbed combine : mouse_select_command_output : '
      .. action_alias
      .. ' --config ksb_builtin_last_visited_cmd_output',
  }

  local builtin_command_configs = vim.tbl_map(function(config)
    return config:gsub(
      '^.*map%s%S+.*kitty_scrollback_nvim',
      'kitty @ kitten ' .. kitty_scrollback_kitten
    )
  end, builtin_map_configs)
  table.insert(builtin_command_configs, '')

  local configs = {}
  local filetype
  if target_gen_modes['maps'] then
    vim.list_extend(configs, alias_config)
    vim.list_extend(configs, builtin_map_configs)
    table.insert(configs, '')
    filetype = 'kitty'
  end
  if target_gen_modes['commands'] then
    vim.list_extend(configs, builtin_command_configs)
    filetype = 'sh'
  end
  if #vim.tbl_values(target_gen_modes) > 1 then
    filetype = nil
  end

  local bufid = vim.api.nvim_create_buf(true, true)
  vim.api.nvim_set_option_value('filetype', filetype or '', {
    buf = bufid,
  })
  vim.api.nvim_set_current_buf(bufid)
  vim.api.nvim_buf_set_lines(bufid, 0, -1, false, configs)

  if #vim.api.nvim_list_uis() == 0 then -- if nvim is running in headless mode
    for _, line in pairs(configs) do
      vim.print(line)
    end
    M.quit_all()
  end
end

M.checkhealth = function()
  local kitty_scrollback_kitten = vim.fn.fnamemodify(
    vim.api.nvim_get_runtime_file('python/kitty_scrollback_nvim.py', false)[1],
    ':p'
  )
  if vim.fn.has('nvim-0.10') == 1 then
    vim
      .system({
        -- fallback to 'kitty' because checkhealth can be called outside of standard setup flow
        (p and p.kitty_data and p.kitty_data.kitty_path) and p.kitty_data.kitty_path or 'kitty',
        '@',
        'kitten',
        '--match=recent:0',
        kitty_scrollback_kitten,
        '--config',
        'ksb_builtin_checkhealth',
      })
      :wait()
  else
    -- fallback on checkhealth for earlier versions of nvim
    vim.cmd('checkhealth kitty-scrollback') -- prefer vim.cmd('checkhealth') over vim.cmd.checkhealth to support older versions of neovim
  end
end

--- Try to close Kitty loading window
--- The loading window is launched in the background, so first wait for the launch and report a failure
--- If the first attempt to close fails, then list all Kitty windows to see if window exists
--- If the window does exist, then reattempt to close the window and report error on failure
M.close_kitty_loading_window = function()
  ksb_kitty_cmds.wait_kitty_loading_window()
  local close_ok, close_result = ksb_kitty_cmds.close_kitty_loading_window(true)
  if not close_ok then
    if
      close_result
      and close_result.stderr
      and close_result.stderr:match('.*No matching windows.*')
    then
      local ok, kitty_windows_result = ksb_kitty_cmds.list_kitty_windows()
      if not ok then
        return
      end
      local kitty_windows = vim.json.decode(kitty_windows_result.stdout)
      local var_name, var_value = ksb_kitty_cmds.loading_window_var()
      for _, kitty_window in pairs(kitty_windows) do
        for _, tab in pairs(kitty_window.tabs) do
          for _, window in pairs(tab.windows) do
            if window.user_vars and window.user_vars[var_name] == var_value then
              -- the close error is valid, attempt one more time to properly display error to user
              vim.defer_fn(ksb_kitty_cmds.close_kitty_loading_window_by_var, 500)
            end
          end
        end
      end
    end
  end
end

--- Try to get Kitty terminal colors
--- If the first attempt fails for the given window id, then reattempt without a window id
---@param kitty_data KsbKittyData
---@return boolean, vim.SystemCompleted
M.get_kitty_colors = function(kitty_data)
  local colors_ok, colors_result = ksb_kitty_cmds.get_kitty_colors(kitty_data, true)
  if not colors_ok then
    if
      colors_result
      and colors_result.stderr
      and colors_result.stderr:match('.*No matching windows.*')
    then
      -- do not specify a window id
      return ksb_kitty_cmds.get_kitty_colors(kitty_data, false, true)
    end
  end
  return colors_ok, colors_result
end

return M
