local h = require('tests.kitty-scrollback.helpers')

-- These tests share one kitty instance, filled with the output of the commands in tests/bashrc

local ksb_dir = h.ksb_dir()
local tmpsock = h.tempsocket(ksb_dir .. 'tmp/')
local kitty_instance

local kitty_cmd = h.debug({
  h.kitty,
  '--listen-on=unix:' .. tmpsock,
  '--config',
  ksb_dir .. 'tests/kitty.conf',
  '--override',
  'shell=' .. h.shell,
  '--override',
  'enabled_layouts=fat:bias=90',
  '--override',
  'initial_window_width=161c',
  '--override',
  'initial_window_height=30c',
  '--override',
  'font_size=18.0',
  '--override',
  'background_opacity=1.0',
  '--session',
  '-', -- read session from stdin
})

local function before_all()
  h.init_nvim()
  vim.fn.mkdir(ksb_dir .. 'tests/workdir', 'p')
  kitty_instance = h.wait_for_kitty_remote_connection(kitty_cmd, tmpsock, {
    stdin = 'cd ' .. ksb_dir .. 'tests/workdir',
  })
  h.feed_kitty({
    h.send_as_string([[source ]] .. ksb_dir .. [[tests/bashrc]]),
    h.with_pause_seconds_before(h.send_without_newline(h.clear())),
    h.with_pause_seconds_before(h.send_as_string([[banner]])),
    h.with_pause_seconds_before(h.send_as_string([[ksb_tree]])),
    h.with_pause_seconds_before(h.send_as_string([[loldino]])),
    h.with_pause_seconds_before(h.send_as_string([[lolbanner]])),
    h.with_pause_seconds_before(h.send_as_string([[
colortest


    ]])),
  })
  h.pause_seconds()
end

local function after_all()
  kitty_instance:kill(2)
  kitty_instance = nil
  vim.fn.delete(vim.fn.fnamemodify(tmpsock, ':p:h'), 'rf')
end

describe('kitty-scrollback.nvim get text', function()
  before_all()

  before_each(h.pause_seconds)
  after_each(h.kitty_remote_close_window)

  it('should show the last command output with ksb_builtin_last_cmd_output', function()
    h.kitty_remote_kitten_kitty_scrollback_nvim({
      '--config',
      'ksb_builtin_last_cmd_output',
    })
    h.assert_screen_starts_with(h.feed_kitty(nil, { pause_seconds_after = 5 }), {
      stdout = h.with_status_win(
        [[
NORMAL bold  dim   itali under rever strik  BRIGHT bold  dim   itali under rever strik
\e[30m \e[1m \e[2m \e[3m \e[4m \e[7m \e[9m  \e[90m \e[1m \e[2m \e[3m \e[4m \e[7m \e[9m
\e[31m \e[1m \e[2m \e[3m \e[4m \e[7m \e[9m  \e[91m \e[1m \e[2m \e[3m \e[4m \e[7m \e[9m
\e[32m \e[1m \e[2m \e[3m \e[4m \e[7m \e[9m  \e[92m \e[1m \e[2m \e[3m \e[4m \e[7m \e[9m
\e[33m \e[1m \e[2m \e[3m \e[4m \e[7m \e[9m  \e[93m \e[1m \e[2m \e[3m \e[4m \e[7m \e[9m
\e[34m \e[1m \e[2m \e[3m \e[4m \e[7m \e[9m  \e[94m \e[1m \e[2m \e[3m \e[4m \e[7m \e[9m
\e[35m \e[1m \e[2m \e[3m \e[4m \e[7m \e[9m  \e[95m \e[1m \e[2m \e[3m \e[4m \e[7m \e[9m
\e[36m \e[1m \e[2m \e[3m \e[4m \e[7m \e[9m  \e[96m \e[1m \e[2m \e[3m \e[4m \e[7m \e[9m
\e[37m \e[1m \e[2m \e[3m \e[4m \e[7m \e[9m  \e[97m \e[1m \e[2m \e[3m \e[4m \e[7m \e[9m
TRUECOLOR                                                                              
]],
        168
      ),
    })
  end)

  it(
    'should show the last visited command output with ksb_builtin_last_visited_cmd_output',
    function()
      h.move_to_first_prompt()

      h.kitty_remote_kitten_kitty_scrollback_nvim({
        '--config',
        'ksb_builtin_last_visited_cmd_output',
      })

      h.assert_screen_starts_with(h.feed_kitty(nil, { pause_seconds_after = 5 }), {
        stdout = h.with_status_win(
          [[
        _     _ _____ _______ _______ __   __     _______ _______  ______  _____                ______  _______ _______ _     _   __   _ _    _ _____ ____ 
        |____/    |      |       |      \_/   ___ |______ |       |_____/ |     | |      |      |_____] |_____| |       |____/    | \  |  \  /    |   |  |  |
        |    \_ __|__    |       |       |        ______| |_____  |    \_ |_____| |_____ |_____ |_____] |     | |_____  |    \_ . |  \_|   \/   __|__ |  |  |
]],
          168
        ),
      })
      h.kitty_remote_close_window()
      h.move_forward_one_prompt()
      h.kitty_remote_kitten_kitty_scrollback_nvim({
        '--config',
        'ksb_builtin_last_visited_cmd_output',
      })
      h.assert_screen_starts_with(h.feed_kitty(nil, { pause_seconds_after = 5 }), {
        stdout = h.with_status_win(
          [[
../kitty-scrollback.nvim/lua
└── kitty-scrollback
   ├── api.lua
   ├── autocommands.lua
   ├── backport
   │  ├── _system.lua
   │  ├── backport-sha.json
   │  ├── init.lua
   │  └── README.md
   ├── configs
   │  ├── builtin.lua
   │  └── example.lua
   ├── footer_win.lua
   ├── health.lua
   ├── highlights.lua
]],
          168
        ),
      })
    end
  )

  it('should show only the screen with extent screen', function()
    h.move_to_last_prompt()
    h.kitty_remote_kitten_kitty_scrollback_nvim({
      '--config',
      'ksb_example_get_text_screen',
    })
    h.assert_screen_starts_with(h.feed_kitty(nil, { pause_seconds_after = 6 }), {
      stdout = h.with_status_win(
        [[
         _____          ..-~             ~-..-~
        |     |   \~~~\.'                    `./~~~/
       ---------   \__/                        \__/
      .'  O    \     /               /       \  "
     (_____,    `._.'               |         }  \/~~~/
      `----.          /       }     |        /    \__/
            `-.      |       /      |       /      `. ,~~|
                ~-.__|      /_ - ~ ^|      /- _      `..-'
                     |     /        |     /     ~-.     `-. _  _  _
                     |_____|        |_____|         ~ - . _ _ _ _ _>
$ lolbanner
        _     _ _____ _______ _______ __   __     _______ _______  ______  _____                ______  _______ _______ _     _   __   _ _    _ _____ _______
        |____/    |      |       |      \_/   ___ |______ |       |_____/ |     | |      |      |_____] |_____| |       |____/    | \  |  \  /    |   |  |  |
        |    \_ __|__    |       |       |        ______| |_____  |    \_ |_____| |_____ |_____ |_____] |     | |_____  |    \_ . |  \_|   \/   __|__ |  |  |
]],
        168
      ),
    })
  end)

  after_all()
end)
