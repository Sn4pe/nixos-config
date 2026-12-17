-- lazygit flotante. Con `e` el archivo se abre en la ventana desde la que se lanzó, no en un nvim
-- anidado: el os.edit de la config de lazygit habla con este nvim por $NVIM (focus_origin, --remote, close)
local utils = require("config.utils")

local M = {}

local origin_win
local lazygit_buf

function M.open()
  origin_win = vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.b[buf].lazygit = true
  utils.open_floating_window(buf, "lazygit")
  local win = vim.api.nvim_get_current_win()
  lazygit_buf = buf
  vim.fn.jobstart({ "lazygit" }, {
    term = true,
    on_exit = function()
      if vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_win_close(win, true)
      end
      if vim.api.nvim_buf_is_valid(buf) then
        vim.api.nvim_buf_delete(buf, { force = true })
      end
    end,
  })
  vim.cmd.startinsert()
end

function M.focus_origin()
  if origin_win and vim.api.nvim_win_is_valid(origin_win) then
    vim.api.nvim_set_current_win(origin_win)
  end
  return ""
end

-- Lo llama lazygit tras abrir el archivo con --remote. Con schedule para que lazygit reciba la
-- respuesta antes de morir
function M.close()
  vim.schedule(function()
    if lazygit_buf and vim.api.nvim_buf_is_valid(lazygit_buf) then
      vim.api.nvim_buf_delete(lazygit_buf, { force = true })
    end
    vim.cmd.stopinsert()
  end)
  return ""
end

return M
