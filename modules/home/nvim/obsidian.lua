local vault = vim.env.HOME .. "/Documentos/Obsidian/dev"
local config_path = vim.env.XDG_CONFIG_HOME or vim.env.HOME .. "/.config"
local obsidian_config_file = config_path .. "/obsidian/obsidian.json"

local workspaces = {}
local function add(path)
  if vim.uv.fs_stat(path) and not vim.iter(workspaces):any(function(w) return w.path == path end) then
    table.insert(workspaces, { name = vim.fs.basename(path), path = path })
  end
end

add(vault)
if vim.uv.fs_stat(obsidian_config_file) then
  for _, app_vault in pairs(vim.json.decode(vim.fn.readblob(obsidian_config_file)).vaults or {}) do
    add(app_vault.path)
  end
end

if #workspaces == 0 then
  return
end

require("obsidian").setup({
  workspaces = workspaces,

  legacy_commands = false,

  checkbox = {
    enabled = true,
    create_new = true,
    order = { " ", "/", "x" },
  },

  file = {
    ignore_filters = {
      ".trash/*",
    },
  },

  footer = {
    enabled = false,
  },

  frontmatter = {
    enabled = false,
  },

  ui = {
    enable = false,
  },
})

vim.keymap.set({ "n" }, "<leader>ow", "<cmd>Obsidian workspace<CR>")
vim.keymap.set({ "n" }, "<leader>of", "<cmd>Obsidian quick_switch<CR>")
vim.keymap.set({ "n" }, "<leader>og", "<cmd>Obsidian search<CR>")
vim.keymap.set({ "n" }, "<leader>od", "<cmd>Obsidian today<CR>")

vim.api.nvim_create_autocmd("User", {
  pattern = "ObsidianNoteEnter",
  callback = function(ev)
    -- No en <C-l>, que es moverse a la ventana de la derecha
    vim.keymap.set({ "n", "v" }, "<leader>ox", "<cmd>Obsidian toggle_checkbox<cr>", {
      buffer = ev.buf,
      desc = "Toggle checkbox",
    })
  end,
})
