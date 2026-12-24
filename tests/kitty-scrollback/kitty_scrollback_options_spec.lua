local h = require('tests.kitty-scrollback.helpers')

describe('kitty-scrollback.nvim options', function()
  h.setup_kitty_per_test()

  it('should run the after_setup, after_launch, and after_ready callbacks', function()
    h.kitty_remote_kitten_kitty_scrollback_nvim({ '--config', 'ksb_example_callbacks' })
    h.assert_screen_match(h.feed_kitty(nil, { pause_seconds_after = 6 }), {
      pattern = table.concat({
        '# kitty%-scrollback after_setup callback triggered @[^\n]*\n',
        '# kitty%-scrollback after_launch callback triggered @[^\n]*\n',
        '# kitty%-scrollback after_ready callback triggered @[^\n]*\n',
      }),
    })
  end)

  it('should restore the original options when restore_options is true', function()
    h.assert_screen_match(
      h.feed_kitty({
        [[echo hello]],
        h.open_kitty_scrollback_nvim({ '--config', 'ksb_example_restore_opts' }),
      }),
      { pattern = '^%s+1 %$ echo hello[^\n]*\n%s+2 hello\n' } -- number was restored to true
    )
  end)

  describe('status_window', function()
    it('should not show the status window when disabled', function()
      h.assert_screen_equals(
        h.feed_kitty({
          [[echo hello]],
          h.open_kitty_scrollback_nvim({ '--config', 'ksb_example_status_win_disabled' }),
        }),
        {
          stdout = [[
$ echo hello
hello
$
]],
          cursor_y = 3,
          cursor_x = 3,
        }
      )
    end)

    it('should show a timer while waiting when show_timer is true', function()
      h.kitty_remote_kitten_kitty_scrollback_nvim({
        '--config',
        'ksb_example_status_win_show_timer',
      })
      -- the elapsed timer is only shown before 4.5s when show_timer is true
      h.pause_seconds(2)
      h.assert_screen_match(h.feed_kitty(), { pattern = '%d+%.%ds' })
    end)
  end)

  describe('kitten arguments', function()
    it('should pass --nvim-args to nvim', function()
      h.kitty_remote_kitten_kitty_scrollback_nvim({
        '--nvim-args',
        '-c',
        'colorscheme darkblue',
      })
      h.assert_screen_match(
        h.feed_kitty({
          h.with_pause_seconds_before([[:colorscheme]], 2),
        }),
        { pattern = '\ndarkblue\n' }
      )
    end)

    it('should pass --env to nvim with --no-nvim-args', function()
      h.kitty_remote_kitten_kitty_scrollback_nvim({
        '--no-nvim-args',
        '--env',
        'NVIM_APPNAME=ksb-nvim',
      })
      h.assert_screen_match(
        h.feed_kitty({
          h.with_pause_seconds_before([[:lua vim.print(vim.env.NVIM_APPNAME)]], 2),
        }),
        { pattern = '\nksb%-nvim\n' }
      )
    end)
  end)
end)
