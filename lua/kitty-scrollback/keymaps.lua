---@mod kitty-scrollback.keymaps
local ksb_api = require('kitty-scrollback.api')
local ksb_util = require('kitty-scrollback.util')
local plug = ksb_util.plug_mapping_names

---@type KsbPrivate
local p ---@diagnostic disable-line: unused-local

---@type KsbOpts
local opts ---@diagnostic disable-line: unused-local

local M = {}

local function set_default(modes, lhs, rhs, keymap_opts)
  for _, mode in pairs(modes) do
    if vim.fn.hasmapto(rhs, mode) == 0 then
      vim.keymap.set(mode, lhs, rhs, keymap_opts)
    end
  end
end

local function set_global_defaults()
  set_default({ 'v' }, '<leader>Y', plug.VISUAL_YANK_LINE, {})
  set_default({ 'v' }, '<leader>y', plug.VISUAL_YANK, {})
  set_default({ 'n' }, '<leader>Y', plug.NORMAL_YANK_END, {})
  set_default({ 'n' }, '<leader>y', plug.NORMAL_YANK, {})
  set_default({ 'n' }, '<leader>yy', plug.YANK_LINE, {})

  set_default({ 'n' }, 'q', plug.CLOSE_OR_QUIT_ALL, {})
  set_default({ 'n', 't', 'i' }, '<c-c>', plug.QUIT_ALL, {})

  set_default({ 'v' }, '<c-cr>', plug.EXECUTE_VISUAL_CMD, {})
  set_default({ 'v' }, '<s-cr>', plug.PASTE_VISUAL_CMD, {})
end

M.setup = function(private, options)
  p = private ---@diagnostic disable-line: unused-local
  opts = options

  -- always define <Plug> mappings so that user keymaps work when the default keymaps are disabled
  vim.keymap.set({ 'n' }, plug.CLOSE_OR_QUIT_ALL, vim.schedule_wrap(ksb_api.close_or_quit_all), {})
  vim.keymap.set({ 'n', 't', 'i' }, plug.QUIT_ALL, ksb_api.quit_all, {})

  vim.keymap.set({ 'v' }, plug.VISUAL_YANK_LINE, '"+Y', {})
  vim.keymap.set({ 'v' }, plug.VISUAL_YANK, '"+y', {})
  vim.keymap.set({ 'v' }, plug.EXECUTE_VISUAL_CMD, ksb_api.execute_visual_command, {})
  vim.keymap.set({ 'v' }, plug.PASTE_VISUAL_CMD, ksb_api.paste_visual_command, {})
  vim.keymap.set({ 'n' }, plug.NORMAL_YANK_END, '"+y$', {})
  vim.keymap.set({ 'n' }, plug.NORMAL_YANK, '"+y', {})
  vim.keymap.set({ 'n' }, plug.YANK_LINE, '"+yy', {})

  if opts.keymaps_enabled then
    set_global_defaults()
  end
end

return M
