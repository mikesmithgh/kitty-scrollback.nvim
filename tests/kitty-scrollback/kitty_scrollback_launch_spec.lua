local h = require('tests.kitty-scrollback.helpers')

---@param count integer
---@param prefix string?
---@return string lines `# 1` through `# <count>`, one per line, each with an optional prefix
local function numbered_lines(count, prefix)
  local lines = {}
  for i = 1, count do
    table.insert(lines, (prefix or '') .. '# ' .. i)
  end
  return table.concat(lines, '\n')
end

describe('kitty-scrollback.nvim launch', function()
  h.setup_kitty_per_test()

  describe('cursor position', function()
    it('should position the cursor on the prompt when the scrollback has one line', function()
      h.assert_screen_equals(h.feed_kitty({ h.open_kitty_scrollback_nvim() }), {
        stdout = h.with_status_win([[
$
]]),
        cursor_y = 1,
        cursor_x = 3,
      })
    end)

    it('should position the cursor on the last line when the screen is exactly full', function()
      h.assert_screen_equals(
        h.feed_kitty({
          h.send_without_newline(h.send_as_string(numbered_lines(30))),
          h.open_kitty_scrollback_nvim(),
        }),
        {
          stdout = h.with_status_win(numbered_lines(30, '$ ') .. '\n'),
          cursor_y = 30,
          cursor_x = 7,
        }
      )
    end)

    it(
      'should position the cursor on the last line when the scrollback overflows the screen',
      function()
        h.assert_screen_equals(
          h.feed_kitty({
            h.send_without_newline(h.send_as_string(numbered_lines(31))),
            h.open_kitty_scrollback_nvim(),
          }),
          {
            stdout = h.with_status_win((numbered_lines(31, '$ '):gsub('^[^\n]*\n', '')) .. '\n'),
            cursor_y = 30,
            cursor_x = 7,
          }
        )
      end
    )
  end)

  it('should set the KITTY_SCROLLBACK_NVIM environment variable', function()
    h.assert_screen_match(
      h.feed_kitty({
        h.open_kitty_scrollback_nvim(),
        h.with_pause_seconds_before([[:lua vim.print(vim.env.KITTY_SCROLLBACK_NVIM)]], 1),
      }),
      {
        pattern = [[
.*vim.env.KITTY_SCROLLBACK_NVIM.*
true
Press ENTER or type command to continue.*]],
      }
    )
  end)

  it('should temporarily block user input on start', function()
    h.kitty_remote_kitten_kitty_scrollback_nvim()
    h.assert_screen_not_match(
      h.feed_kitty({
        h.send_without_newline([[aa]]),
        h.send_without_newline(h.control_c()),
      }),
      { pattern = 'Error' }
    )
  end)

  it(
    'should create a tempfile for the scrollback buffer when scrollback_tempfile is enabled',
    function()
      h.kitty_remote_kitten_kitty_scrollback_nvim({ '--config', 'ksb_example_scrollback_tempfile' })
      h.assert_screen_match(
        h.feed_kitty({
          h.with_pause_seconds_before(
            h.send_without_newline(
              [[:=vim.api.nvim_buf_get_name(0):match('^term://.*:kitty%-scrollback%.nvim$') == nil]]
            )
          ),
          [[ and vim.fn.filereadable(vim.api.nvim_buf_get_name(0)) == 1]],
        }),
        {
          pattern = [[
.*
true
Press ENTER or type command to continue.*]],
        }
      )
    end
  )
end)
