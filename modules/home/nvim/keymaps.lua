local utils = require("config.utils")

vim.g.mapleader = " "
vim.g.maplocalleader = ","

-- Teclado es: ñ es la tecla del ; inglés, - la del / y ç/Ç sustituyen a ]/[ (AltGr)
vim.keymap.set({ "n", "x" }, "ñ", ":")
vim.keymap.set({ "n", "x", "o" }, "-", "/")
vim.keymap.set({ "n", "x", "o" }, "ç", "]", { remap = true })
vim.keymap.set({ "n", "x", "o" }, "Ç", "[", { remap = true })

local function getDiagnosticJumpFunction(count)
  return function()
    vim.diagnostic.jump({
      count = count,
      severity = {
        min = vim.diagnostic.severity.WARN,
      },
      wrap = true,
    })
  end
end

-- Keep screen centered on jumps
vim.keymap.set("n", "<C-d>", "<C-d>zz")
vim.keymap.set("n", "<C-u>", "<C-u>zz")
vim.keymap.set("n", "n", "nzzzv")
vim.keymap.set("n", "N", "Nzzzv")

-- Split navigation
vim.keymap.set({ "n", "v" }, "<C-h>", "<C-w>h")
vim.keymap.set({ "n", "v" }, "<C-j>", "<C-w>j")
vim.keymap.set({ "n", "v" }, "<C-k>", "<C-w>k")
vim.keymap.set({ "n", "v" }, "<C-l>", "<C-w>l")

-- LSP
vim.keymap.set({ "n" }, "gd", vim.lsp.buf.definition, { desc = "Go to definition under cursor" })
vim.keymap.set({ "n" }, "<leader>dp", getDiagnosticJumpFunction(-1), { desc = "Go to previous diagnostic" })
vim.keymap.set({ "n" }, "<leader>dn", getDiagnosticJumpFunction(1), { desc = "Go to next diagnostic" })

-- Tools
vim.keymap.set({ "n" }, "<leader>lg", require("config.lazygit").open, { desc = "Open lazygit in a floating window" })

-- Contexto para el agente
-- En <leader>c y no <leader>y: <leader>y{motion} es copiar al portapapeles
vim.keymap.set("n", "<leader>cf", function()
  utils.yank_path_with_line(":.")
end, { desc = "Copy relative path#Lline" })
vim.keymap.set("n", "<leader>cp", function()
  utils.yank_path_with_line(":p")
end, { desc = "Copy absolute path#Lline" })
vim.keymap.set("x", "<leader>cc", "<Esc><Cmd>lua require('config.utils').copy_as_codeblock()<CR>", {
  desc = "Copy selection as a Markdown code block",
})
vim.keymap.set("n", "<leader>cn", utils.add_note_for_line, { desc = "Add a note for the agent on this line" })
vim.keymap.set("x", "<leader>cn", "<Esc><Cmd>lua require('config.utils').add_note_for_selection()<CR>", {
  desc = "Add a note for the agent on the selection",
})
vim.keymap.set("n", "<leader>cs", function()
  utils.send_notes(false)
end, { desc = "Send the pending notes to a Claude session" })
vim.api.nvim_create_autocmd("VimLeavePre", {
  callback = function()
    utils.send_notes(true)
  end,
})

-- Clipboard
vim.keymap.set({ "n", "v" }, "<leader>y", '"+y', { desc = "Copy to system's clipboard" })
vim.keymap.set({ "n", "v" }, "<leader>p", '"+p', { desc = "Paste from system's clipboard" })
