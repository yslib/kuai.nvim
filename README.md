# kuai.nvim

Run the Kuai REPL in a Neovim terminal. Send a line, a selection or an
unsaved buffer to the same session. Requires Neovim 0.11+ and `kuai` on PATH.

## Install

With Neovim 0.12+ and `vim.pack`:

```lua
vim.pack.add({ "https://github.com/yslib/kuai.nvim" })
require("kuai").setup({ keymap = "<C-e>" })
```

Setup is optional. Set `keymap` to send the whole buffer in Normal mode and
the exact selection in Visual mode. The mapping applies only to Kuai buffers.
Omit `keymap` or set it to `false` to keep the commands without a mapping.
Use `cmd = { "/path/to/kuai" }` in the same options table to change the executable.

## Usage

| Command | Action |
| --- | --- |
| `:KuaiRepl` | Open or focus the REPL |
| `:KuaiSend` | Send the current line or a range such as `:2,5KuaiSend` |
| `:KuaiSendBuffer` | Send the current buffer |
| `:KuaiHide` | Hide the terminal and keep the session |
| `:KuaiRestart` | Start a fresh session |
| `:KuaiStop` | Stop the session |

Sending opens the REPL automatically and keeps focus in the source window.
Kuai restores your terminal draft and cursor after each send. In the terminal,
press `Ctrl-C` to cancel the current input or `Ctrl-D` to exit without running it.

Run `nvim --clean --headless -l tests/repl.lua` from the plugin root to test
against an installed Kuai executable.
