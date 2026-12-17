# kuai.nvim

Run the Kuai REPL in a Neovim terminal. Send a line, a selection or an
unsaved buffer to the same session. Requires Neovim 0.11+ and `kuai` on PATH.

## Install

With Neovim 0.12+ and `vim.pack`:

```lua
vim.pack.add({ "https://github.com/yslib/kuai.nvim" })
```

To use a different executable, call `require("kuai").setup({ cmd = { "/path/to/kuai" } })`.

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
For optional buffer-local mappings, add this to `after/ftplugin/kuai.lua`:

```lua
vim.keymap.set("n", "<C-e>", "<Cmd>KuaiSendBuffer<CR>", { buffer = true })
vim.keymap.set("x", "<C-e>", require("kuai").send_selection, { buffer = true })
```

Run `nvim --clean --headless -l tests/repl.lua` from the plugin root to test
against an installed Kuai executable.
