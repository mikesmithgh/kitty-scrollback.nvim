local assert = require('luassert.assert')

describe('kitty-scrollback.nvim keymaps', function()
  local ksb_keymaps = require('kitty-scrollback.keymaps')

  local plug_mappings = {
    { 'v', '<Plug>(KsbVisualYankLine)' },
    { 'v', '<Plug>(KsbVisualYank)' },
    { 'n', '<Plug>(KsbNormalYankEnd)' },
    { 'n', '<Plug>(KsbNormalYank)' },
    { 'n', '<Plug>(KsbYankLine)' },
    { 'n', '<Plug>(KsbCloseOrQuitAll)' },
    { 'n', '<Plug>(KsbQuitAll)' },
    { 't', '<Plug>(KsbQuitAll)' },
    { 'i', '<Plug>(KsbQuitAll)' },
    { 'v', '<Plug>(KsbExecuteVisualCmd)' },
    { 'v', '<Plug>(KsbPasteVisualCmd)' },
  }

  local default_mappings = {
    { 'v', '<leader>Y' },
    { 'v', '<leader>y' },
    { 'n', '<leader>Y' },
    { 'n', '<leader>y' },
    { 'n', '<leader>yy' },
    { 'n', 'q' },
    { 'n', '<c-c>' },
    { 't', '<c-c>' },
    { 'i', '<c-c>' },
    { 'v', '<c-cr>' },
    { 'v', '<s-cr>' },
  }

  local function is_mapped(mapping)
    return not vim.tbl_isempty(vim.fn.maparg(mapping[2], mapping[1], false, true))
  end

  local function assert_mapped(mappings, expected)
    for _, mapping in ipairs(mappings) do
      assert.are.equal(expected, is_mapped(mapping), table.concat(mapping, ' '))
    end
  end

  before_each(function()
    vim.cmd('mapclear | mapclear! | tmapclear')
  end)

  it('should define plug and default mappings when keymaps_enabled is true', function()
    ksb_keymaps.setup({}, { keymaps_enabled = true })
    assert_mapped(plug_mappings, true)
    assert_mapped(default_mappings, true)
    assert.are.equal('<Plug>(KsbVisualYankLine)', vim.fn.maparg('<leader>Y', 'v'))
    assert.are.equal('"+Y', vim.fn.maparg('<Plug>(KsbVisualYankLine)', 'v'))
  end)

  it('should only define plug mappings when keymaps_enabled is false', function()
    ksb_keymaps.setup({}, { keymaps_enabled = false })
    assert_mapped(plug_mappings, true)
    assert_mapped(default_mappings, false)
  end)

  it('should not set the default key when the plug mapping is already mapped', function()
    vim.keymap.set('n', '<Esc>', '<Plug>(KsbCloseOrQuitAll)', {})
    ksb_keymaps.setup({}, { keymaps_enabled = true })
    assert_mapped({ { 'n', '<Esc>' } }, true)
    assert_mapped({ { 'n', 'q' } }, false)
  end)
end)
