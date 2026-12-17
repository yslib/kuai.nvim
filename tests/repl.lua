-- From the plugin root, run nvim --clean --headless -l tests/repl.lua.
local api = vim.api
vim.opt.runtimepath:prepend(vim.fn.getcwd())
vim.cmd("runtime plugin/kuai.lua")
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

local source = api.nvim_get_current_buf()
local function set(lines)
    api.nvim_buf_set_lines(source, 0, -1, false, lines)
end

set({ '@extern("sys_print") func print(x:Any);', 'let x = 13;', 'print(x * 7);' })
vim.cmd("KuaiSendBuffer")
expect("91")
assert(api.nvim_get_current_buf() == source)
local first = terminal()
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
require("kuai").send_selection()
expect("90")
vim.cmd("KuaiStop")
assert(not terminal())
print("Kuai REPL open, hide, reuse, restart, stop, buffer, range, line and selection passed")
