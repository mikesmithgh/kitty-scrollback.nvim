local assert = require('luassert.assert')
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

  it('should not execute Lua from the window title', function()
    -- closes a [[ ]] string, runs a function, and reopens the string so that the command stays valid
    local title = ']]..(function() vim.g.ksb_injected = 1 return [[]] end)()..[['
    -- record the title received by the plugin before launching as usual
    local record_title = table.concat({
      'autocmd User KittyScrollbackLaunch lua',
      "local launch = require('kitty-scrollback.launch')",
      'local setup_and_launch = launch.setup_and_launch',
      'launch.setup_and_launch = function(data)',
      'vim.g.ksb_title = vim.json.decode(data).window_title',
      'return setup_and_launch(data)',
      'end',
    }, ' ')

    assert.are.equal(0, h.kitty_remote_set_window_title(title).code)
    h.kitty_remote_kitten_kitty_scrollback_nvim({
      '--env',
      'KSB_EXPECTED_TITLE=' .. title,
      '--nvim-args',
      '--cmd',
      record_title,
    })
    h.assert_screen_match(
      h.feed_kitty({
        h.with_pause_seconds_before(
          [[:lua vim.print({ vim.g.ksb_injected or 0, vim.g.ksb_title == vim.env.KSB_EXPECTED_TITLE, vim.bo.filetype })]],
          2
        ),
      }),
      { pattern = '\n{ 0, true, "kitty%-scrollback" }\n' }
    )
  end)

  it('should not display a hit-enter prompt for messages during startup', function()
    h.kitty_remote_kitten_kitty_scrollback_nvim({
      '--nvim-args',
      '-c',
      [[lua vim.g.ksb_messagesopt = vim.o.messagesopt vim.api.nvim_echo({ { 'ksb one\nksb two\nksb three' } }, true, {})]],
    })
    h.assert_screen_not_match(h.feed_kitty({}), { pattern = 'Press ENTER' })
    -- the message is kept in the history and the original option is restored
    h.assert_screen_match(
      h.feed_kitty({
        [[:lua vim.print({ vim.fn.execute('messages'):match('ksb three'), vim.o.messagesopt == vim.g.ksb_messagesopt, vim.bo.filetype })]],
      }),
      { pattern = '\n{ "ksb three", true, "kitty%-scrollback" }\nPress ENTER' }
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
