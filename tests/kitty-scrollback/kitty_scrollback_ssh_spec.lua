local h = require('tests.kitty-scrollback.helpers')

local it = it
if not (h.is_github_action and vim.fn.has('linux') == 1) then
  it = function(desc, ...)
    h.ignore(h.color_string('red', 'Test only runs on linux CI! ') .. desc, ...)
  end
end

describe('kitty-scrollback.nvim ssh', function()
  h.setup_kitty_per_test()

  it('should open scrollback buffer over ssh', function()
    h.assert_screen_equals(
      h.feed_kitty({
        h.with_pause_seconds_before(
          [[rm -f ~/.ssh/id_ed25519_ci_test && ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_ci_test -N '']]
        ),
        [[cat ~/.ssh/id_ed25519_ci_test.pub >> ~/.ssh/authorized_keys]],
        [[ssh -o "StrictHostKeyChecking no" -i ~/.ssh/id_ed25519_ci_test localhost]],
        h.with_pause_seconds_before([[TERM=xterm]]),
        [[clear; \]],
        [==[[ -n "$SSH_CONNECTION" ] && echo "You are connected via SSH." || echo "You are not connected via SSH."; \]==],
        [[read -r]],
        h.open_kitty_scrollback_nvim(),
      }),
      {
        stdout = h.with_status_win([[
You are connected via SSH.
]]),
        cursor_y = 2,
        cursor_x = 1,
      }
    )
  end)

  it('should open scrollback buffer over kitten ssh', function()
    h.assert_screen_equals(
      h.feed_kitty({
        h.with_pause_seconds_before(
          [[rm -f ~/.ssh/id_ed25519_ci_test && ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_ci_test -N '']]
        ),
        [[cat ~/.ssh/id_ed25519_ci_test.pub >> ~/.ssh/authorized_keys]],
        [[kitty +kitten ssh -o "StrictHostKeyChecking no" -i ~/.ssh/id_ed25519_ci_test localhost]],
        h.with_pause_seconds_before([[clear; \]]),
        [==[[ -n "$SSH_CONNECTION" ] && echo "You are connected via SSH." || echo "You are not connected via SSH."; \]==],
        [[read -r]],
        h.open_kitty_scrollback_nvim(),
      }),
      {
        stdout = h.with_status_win([[
You are connected via SSH.
]]),
        cursor_y = 2,
        cursor_x = 1,
      }
    )
  end)
end)
