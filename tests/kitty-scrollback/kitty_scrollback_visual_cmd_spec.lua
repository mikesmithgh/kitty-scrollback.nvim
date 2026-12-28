local h = require('tests.kitty-scrollback.helpers')

describe('kitty-scrollback.nvim visual selection commands', function()
  h.setup_kitty_per_test()

  it('should execute visual selection in Kitty (visual mode linewise)', function()
    h.assert_screen_equals(
      h.feed_kitty({
        [[echo echo start stop]],
        h.open_kitty_scrollback_nvim(),
        h.with_pause_seconds_before(h.send_without_newline([[kV]])),
        h.send_without_newline(h.control_enter()),
      }),
      {
        stdout = [[
$ echo echo start stop
echo start stop
$ echo start stop
start stop
$ 
]],
        cursor_y = 5,
        cursor_x = 3,
      }
    )
  end)

  it('should paste visual selection to Kitty (visual mode per character mode)', function()
    h.assert_screen_equals(
      h.feed_kitty({
        [[echo echo start echo stop]],
        h.open_kitty_scrollback_nvim(),
        h.with_pause_seconds_before(h.send_without_newline([[k$]])),
        h.send_without_newline([[vBB]]),
        h.send_without_newline(h.shift_enter()),
      }),
      {
        stdout = [[
$ echo echo start echo stop
echo start echo stop
$ echo stop
]],
        cursor_y = 3,
        cursor_x = 12,
      }
    )
  end)

  it('should paste visual selection to Kitty (visual mode linewise)', function()
    h.assert_screen_equals(
      h.feed_kitty({
        [[echo echo start stop]],
        h.open_kitty_scrollback_nvim(),
        h.with_pause_seconds_before(h.send_without_newline([[kV]])),
        h.send_without_newline(h.shift_enter()),
      }),
      {
        stdout = [[
$ echo echo start stop
echo start stop
$ echo start stop
]],
        cursor_y = 3,
        cursor_x = 18,
      }
    )
  end)

  it('should paste visual selection to Kitty (visual mode blockwise)', function()
    h.assert_screen_equals(
      h.feed_kitty({
        [[echo aaecho start stop]],
        h.open_kitty_scrollback_nvim(),
        h.with_pause_seconds_before(h.send_without_newline([[k]])),
        h.send_without_newline(h.control_v()),
        h.send_without_newline([[kww]]),
        h.send_without_newline(h.shift_enter()),
      }),
      {
        stdout = [[
$ echo aaecho start stop
aaecho start stop
$ echo aaecho s
echo start st
]],
        cursor_y = 4,
        cursor_x = 14,
      }
    )
  end)
end)
