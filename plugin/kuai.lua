if vim.g.loaded_kuai then
    return
end
vim.g.loaded_kuai = true

vim.filetype.add({ extension = { ku = "kuai" } })

local command = vim.api.nvim_create_user_command

command("KuaiRepl", function() require("kuai").open() end, { desc = "Open the Kuai REPL" })
command("KuaiHide", function() require("kuai").hide() end, { desc = "Hide the Kuai REPL" })
command("KuaiStop", function() require("kuai").stop() end, { desc = "Stop the Kuai REPL" })
command("KuaiRestart", function()
    require("kuai").stop()
    require("kuai").open()
end, { desc = "Restart the Kuai REPL" })

command("KuaiSend", function(opts)
    require("kuai").send(vim.api.nvim_buf_get_lines(0, opts.line1 - 1, opts.line2, false))
end, { range = true, desc = "Send the current line or range to Kuai" })

command("KuaiSendBuffer", function()
    require("kuai").send(vim.api.nvim_buf_get_lines(0, 0, -1, false))
end, { desc = "Send the current buffer to Kuai" })
