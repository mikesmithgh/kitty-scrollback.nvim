# kitty-scrollback.nvim

## Running tests
kitty-scrollback.nvim uses [plenary.nvim](https://github.com/nvim-lua/plenary.nvim)'s [plenary.tests_harness](https://github.com/nvim-lua/plenary.nvim?tab=readme-ov-file#plenarytest_harness) as its
testing harness.

- Execute tests from the command line (preferred)
```sh
make test # run all tests excluding the get_text tests
make test-sequential # run all tests excluding the get_text tests sequentially
make test-all # run all tests
make test-all-sequential # run all tests sequentially, this is useful for machines with limited resources
```

- Execute tests from Neovim
  - Run entire tests directory:
    ```vim
    :PlenaryBustedDirectory tests
    ```
  - Run currently open file
    ```vim
    :PlenaryBustedFile %
    ```

## Troubleshooting

### Github Actions

#### Interactive debugging 

- Run the workflow [tests](https://github.com/mikesmithgh/kitty-scrollback.nvim/actions/workflows/tests.yml)
  - Check `enable_debug_vnc` to enable TurboVNC, ngrok, and tmate debugging
    - This allows you to connect to the Github runner via vnc (for GUI) and ssh
    - Troubleshooting:
      - If the Github runner timers out and requires a login, you can ssh into the tmate session and restart VNC.
      ```sh
      export PATH="/opt/TurboVNC/bin:$PATH"
      vncserver -kill :1
      vncserver -geometry 2560x1080 -SecurityTypes None
      ```
  - Check `enable_debug_tmate` to enable tmate debugging
    - This allows you to connect to the Github runner via ssh

#### Verbose logging 

- Enable verbose logging by running the action with [debug logging](https://docs.github.com/en/actions/monitoring-and-troubleshooting-workflows/enabling-debug-logging) enabled.
  - This can also be achieved by setting `RUNNER_DEBUG` to `1`, `RUNNER_DEBUG=1 make test`

