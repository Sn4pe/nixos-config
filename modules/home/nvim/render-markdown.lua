require("render-markdown").setup({
  completions = { blink = { enabled = true } },
})

vim.keymap.set("n", "<leader>mr", "<cmd>RenderMarkdown buf_toggle<cr>", { desc = "Toggle markdown rendering in this buffer" })
vim.keymap.set("n", "<leader>mR", "<cmd>RenderMarkdown toggle<cr>", { desc = "Toggle markdown rendering everywhere" })
