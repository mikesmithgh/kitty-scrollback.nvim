local h = require('tests.kitty-scrollback.helpers')

local health_ok_pattern = [[
kitty%-scrollback:.*
.*kitty%-scrollback: Neovim version.*
.*%- .*OK NVIM.*
]]

describe('kitty-scrollback.nvim checkhealth', function()
  h.setup_kitty_per_test()

  it('should pass checkhealth when launched from kitty', function()
    h.kitty_remote_kitten_kitty_scrollback_nvim({ '--config', 'ksb_builtin_checkhealth' })
    local actual = h.feed_kitty()
    h.assert_screen_not_match(
      actual,
      { pattern = 'ERROR' },
      'kitty-scrollback.nvim checkhealth had an unexpected health check ERROR'
    )
    h.assert_screen_match(actual, { pattern = health_ok_pattern })
  end)

  it(
    'should warn that no kitty data is available when run outside kitty-scrollback.nvim',
    function()
      local actual = h.feed_kitty({
        h.send_as_string(
          [[nvim --clean +'lua vim.opt.rtp:append("../..") vim.opt.rtp:append("../../kitty-scrollback.nvim") require("kitty-scrollback").setup() vim.cmd("checkhealth kitty-scrollback")']]
        ),
        h.send_without_newline([[zR]]),
      })
      h.assert_screen_not_match(
        actual,
        { pattern = 'ERROR' },
        'kitty-scrollback.nvim checkhealth had an unexpected health check ERROR'
      )
      h.assert_screen_match(actual, {
        pattern = 'WARNING No Kitty data available unable to perform a complete healthcheck',
      })
      h.assert_screen_match(actual, { pattern = health_ok_pattern })
    end
  )
end)
