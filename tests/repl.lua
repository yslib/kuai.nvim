-- From the plugin root, run nvim --clean --headless -l tests/repl.lua.
local api = vim.api
vim.opt.runtimepath:prepend(vim.fn.getcwd())
vim.cmd("runtime plugin/kuai.lua")
vim.cmd("filetype on")
local tmp = vim.fn.tempname()
vim.fn.mkdir(tmp, "p")
vim.fn.chdir(tmp)

local function terminal()
    for _, buf in ipairs(api.nvim_list_bufs()) do
        if vim.bo[buf].buftype == "terminal" then
            return buf
        end
    end
end

local function expect(value)
    local output
    local ok = vim.wait(4000, function()
        output = api.nvim_buf_get_lines(assert(terminal()), 0, -1, false)
        return vim.tbl_contains(output, value)
    end)
    assert(ok, vim.inspect(output))
end

vim.cmd("edit sample.ku")
local source = api.nvim_get_current_buf()
local function set(lines)
    api.nvim_buf_set_lines(source, 0, -1, false, lines)
end

local function press(key)
    api.nvim_feedkeys(api.nvim_replace_termcodes(key, true, false, true), "mx", false)
end

local function mapped(key, mode)
    return vim.fn.maparg(key, mode, false, true).buffer == 1
end

local kuai = require("kuai")
assert(vim.bo.filetype == "kuai")
assert(not mapped("<C-e>", "n"))
kuai.setup({ keymap = "<C-e>" })
assert(mapped("<C-e>", "n") and mapped("<C-e>", "x"))
kuai.setup({ keymap = "<F6>" })
assert(not mapped("<C-e>", "n") and not mapped("<C-e>", "x"))
vim.bo.filetype = "text"
assert(not mapped("<F6>", "n") and not mapped("<F6>", "x"))
vim.bo.filetype = "kuai"
assert(mapped("<F6>", "n") and mapped("<F6>", "x"))

set({ '@extern("sys_print") func print(x:Any);', 'let x = 13;', 'print(x * 7);' })
press("<F6>")
expect("91")
assert(api.nvim_get_current_buf() == source)
local first = terminal()
local job = vim.bo[first].channel
local function type_in_repl(text)
    api.nvim_chan_send(job, text)
end

-- Send a buffer while the cursor is between two digits of a draft.
type_in_repl("24\27[D")
expect(">> 24")
set({ "x + 100" })
press("<F6>")
expect("113")
expect(">> 24")
type_in_repl("3\r")
expect("234")

-- A partially typed continuation must survive a separate submission too.
type_in_repl("let y =\r")
expect(".. ")
type_in_repl("12")
expect(".. 12")
set({ "x + 101" })
press("<F6>")
expect("114")
expect(".. 12")
type_in_repl("3;\r")
expect(".. 123;")
type_in_repl("y\r")
expect("123")

-- Ctrl-C discards the draft but leaves the session alive.
type_in_repl("let x = 999;\3")
expect(">> ")
type_in_repl("x\r")
expect("13")

-- A failed submission also restores the draft and its cursor.
type_in_repl("x + ")
expect(">> x + ")
set({ "missing" })
press("<F6>")
expect(">> missing")
expect(">> x + ")
type_in_repl("2\r")
expect("15")

vim.cmd("KuaiHide")
assert(vim.fn.bufwinid(first) == -1)
vim.cmd("KuaiRepl")
assert(api.nvim_get_current_buf() == first)
vim.cmd("stopinsert")
vim.cmd("wincmd p")

set({ "skip this", '@extern("sys_print") func show(x:Any);', "show(11 * 12);", "skip this" })
vim.cmd("2,3KuaiSend")
expect("132")
assert(terminal() == first)

vim.cmd("KuaiRestart")
vim.cmd("stopinsert")
assert(terminal() ~= first)
vim.cmd("wincmd p")
set({ 'bad', '@extern("sys_print") func print(x:Any); print(23 * 4);' })
api.nvim_win_set_cursor(0, {2, 0})
vim.cmd("KuaiSend")
expect("92")

set({ 'xx @extern("sys_print") func log(x:Any); log(18 * 5); yy' })
vim.cmd("normal! gg03lv$3h")
press("<F6>")
expect("90")
vim.cmd("KuaiStop")
assert(not terminal())

-- Ctrl-D exits without accepting the text being edited.
set({ "40 + 2" })
press("<F6>")
expect("42")
local last = terminal()
local channel = vim.bo[last].channel
api.nvim_chan_send(channel, "7000 + 654\4")
assert(vim.fn.jobwait({ channel }, 4000)[1] == 0)
if api.nvim_buf_is_valid(last) then
    assert(not vim.tbl_contains(api.nvim_buf_get_lines(last, 0, -1, false), "7654"))
    api.nvim_buf_delete(last, { force = true })
end

vim.keymap.set("n", "<F6>", "<Nop>", { buffer = true })
kuai.setup({ keymap = false })
assert(vim.fn.maparg("<F6>", "n") == "<Nop>" and not mapped("<F6>", "x"))
print("Kuai REPL commands, buffer and selection keymaps passed")
