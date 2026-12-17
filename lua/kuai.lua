local api = vim.api
local M = {}
local cmd = { "kuai" }
local session

function M.setup(opts)
    cmd = opts and opts.cmd or { "kuai" }
end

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
    -- Rustyline treats a bracketed paste as a single REPL submission.
    local input = "\27[200~" .. text .. "\27[201~\r"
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

return M
