local api = vim.api
local M = {}
local cmd = { "kuai" }
local session

local function show(buf)
    local win = vim.fn.bufwinid(buf)
    if win == -1 then
        win = api.nvim_open_win(buf, false, { split = "right" })
    end
    return win
end

local function ensure_repl()
    if session and api.nvim_buf_is_valid(session.buf) then
        return session, show(session.buf)
    end
    if vim.fn.executable(cmd[1]) ~= 1 then
        error("Kuai executable not found: " .. cmd[1])
    end

    local repl = { buf = api.nvim_create_buf(false, true), pending = {} }
    local win = show(repl.buf)
    api.nvim_win_call(win, function()
        local tail = ""
        repl.job = vim.fn.jobstart(cmd, {
            term = true,
            on_stdout = function(job, data)
                -- Wait for the first prompt so the terminal accepts bracketed paste.
                if not repl.pending then
                    return
                end
                local chunk = tail .. table.concat(data, "\n")
                if not chunk:find(">> ", 1, true) then
                    tail = chunk:sub(-2)
                    return
                end
                for _, input in ipairs(repl.pending) do
                    api.nvim_chan_send(job, input)
                end
                repl.pending = nil
            end,
            on_exit = function()
                if session == repl then
                    session = nil
                end
            end,
        })
        vim.bo[repl.buf].bufhidden = "hide"
    end)
    session = repl
    return repl, win
end

function M.open()
    local _, win = ensure_repl()
    api.nvim_set_current_win(win)
    vim.cmd.startinsert()
end

function M.hide()
    local win = session and vim.fn.bufwinid(session.buf)
    if win and win ~= -1 then
        api.nvim_win_hide(win)
    end
end

function M.stop()
    if session then
        api.nvim_buf_delete(session.buf, { force = true })
        session = nil
    end
end

function M.send(lines)
    local text = table.concat(lines, "\n")
    if not text:find("%S") then
        return
    end
    local repl = ensure_repl()
    -- Ctrl-] asks Kuai to save the draft before the terminal inserts the paste.
    local input = "\29\27[200~" .. text .. "\27[201~\r"
    if repl.pending then
        table.insert(repl.pending, input)
    else
        api.nvim_chan_send(repl.job, input)
    end
end

function M.send_selection()
    local lines = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), {
        type = vim.fn.mode(),
        exclusive = vim.o.selection == "exclusive",
    })
    vim.cmd("normal! \27")
    M.send(lines)
end

local function send_code()
    if vim.fn.mode() == "n" then
        vim.cmd.KuaiSendBuffer()
    else
        M.send_selection()
    end
end

local function update_keymap(buf, key)
    local previous = vim.b[buf].kuai_repl_key
    if previous == key then
        return
    end
    if previous then
        -- Leave mappings replaced by the user or another plugin alone.
        api.nvim_buf_call(buf, function()
            for _, mode in ipairs({ "n", "x" }) do
                if vim.fn.maparg(previous, mode, false, true).callback == send_code then
                    vim.keymap.del(mode, previous, { buffer = buf })
                end
            end
        end)
    end
    if key then
        vim.keymap.set({ "n", "x" }, key, send_code, { buffer = buf, desc = "Send code to Kuai" })
    end
    vim.b[buf].kuai_repl_key = key
end

function M.setup(opts)
    opts = opts or {}
    cmd = opts.cmd or { "kuai" }
    local group = api.nvim_create_augroup("KuaiRepl", { clear = true })
    local function configure(buf)
        update_keymap(buf, vim.bo[buf].filetype == "kuai" and opts.keymap or nil)
    end
    if opts.keymap then
        api.nvim_create_autocmd("FileType", {
            group = group,
            callback = function(ev) configure(ev.buf) end,
        })
    end
    for _, buf in ipairs(api.nvim_list_bufs()) do
        if api.nvim_buf_is_loaded(buf) then
            configure(buf)
        end
    end
end

return M
