local h = require('tests.kitty-scrollback.helpers')

local notice = { pattern = 'kitty%-scrollback%.nvim/issues/388' }

describe('kitty-scrollback.nvim sunset notice', function()
  local state_home

  h.setup_kitty_per_test()

  before_each(function()
    state_home = vim.fn.tempname()
    vim.fn.mkdir(state_home, 'p')
  end)

  after_each(function()
    vim.fn.setfperm(state_home, 'rwx------')
    vim.fn.delete(state_home, 'rf')
  end)

  local function open(...)
    return h.open_kitty_scrollback_nvim({ '--env', 'XDG_STATE_HOME=' .. state_home, ... })
  end

  local function open_with_option(value)
    return open(
      '--nvim-args',
      '--cmd',
      ([[autocmd User KittyScrollbackLaunch lua require('kitty-scrollback').setup({ { sunset_notice = %s } })]]):format(
        value
      )
    )
  end

  it('should only show the notice the first time by default', function()
    h.assert_screen_match(h.feed_kitty({ open() }), notice)
    h.assert_screen_not_match(h.feed_kitty({ [[:qa!]], open() }), notice)
  end)

  it('should not take focus', function()
    h.assert_screen_match(
      h.feed_kitty({
        open(),
        h.with_pause_seconds_before([[:lua print('filetype=' .. vim.bo.filetype)]], 2),
      }),
      { pattern = '\nfiletype=kitty%-scrollback\n' }
    )
  end)

  it('should not show the notice when it is disabled', function()
    h.assert_screen_not_match(
      h.feed_kitty({
        open_with_option('false'),
      }),
      notice
    )
  end)

  it('should show the notice every time when it is enabled', function()
    h.assert_screen_match(h.feed_kitty({ open_with_option('true') }), notice)
    h.assert_screen_match(h.feed_kitty({ [[:qa!]], open_with_option('true') }), notice)
  end)

  it('should not show the notice when it cannot be tracked', function()
    vim.fn.setfperm(state_home, 'r-x------')
    h.assert_screen_not_match(h.feed_kitty({ open() }), notice)
  end)
end)
