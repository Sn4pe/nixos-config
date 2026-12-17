local M = {}

local function get_floating_window_size()
  local max_height = vim.o.lines - 1
  local max_width = vim.o.columns

  local win_height = math.ceil(max_height / 1.1)
  local win_width = math.ceil(max_width / 1.2)

  return {
    row = math.floor((max_height - win_height) / 2),
    col = math.floor((max_width - win_width) / 2),
    width = win_width,
    height = win_height,
  }
end

function M.open_floating_window(buf, title)
  local win = vim.api.nvim_open_win(
    buf,
    true,
    vim.tbl_extend("force", { relative = "editor", title = title }, get_floating_window_size())
  )

  local autocmd_id = vim.api.nvim_create_autocmd("VimResized", {
    callback = function()
      vim.api.nvim_win_set_config(win, vim.tbl_extend("force", vim.api.nvim_win_get_config(win), get_floating_window_size()))
    end,
  })

  vim.api.nvim_create_autocmd("WinLeave", {
    once = true,
    callback = function()
      vim.api.nvim_del_autocmd(autocmd_id)
    end,
  })
end

-- Para pasarle contexto al agente: ruta#Llínea o la selección como bloque de código (de craftzdog/dotfiles)
local function yank(text, msg)
  vim.fn.setreg("+", text)
  vim.notify(msg or ("Copiado: " .. text))
end

local function diff_side()
  local ok, accessors = pcall(require, "codediff.ui.lifecycle.accessors")
  local sess = ok and accessors.get_session(vim.api.nvim_get_current_tabpage()) or nil
  if not sess then
    return nil
  end
  local buf = vim.api.nvim_get_current_buf()
  local side = buf == sess.modified_bufnr and "modified" or buf == sess.original_bufnr and "original" or nil
  if not side or not sess[side] then
    return nil
  end
  local revision = sess[side .. "_revision"]
  return {
    path = sess[side].relative,
    root = sess.git_root,
    commit = revision and revision:match("^%x+$") and revision:sub(1, 7) or nil,
  }
end

local function file_path(modifier)
  local diff = diff_side()
  if not diff then
    return vim.fn.expand("%" .. modifier), nil
  end
  return modifier == ":p" and diff.root and (diff.root .. "/" .. diff.path) or diff.path, diff
end

local function origin(diff)
  if not diff then
    return ""
  end
  local parts = {}
  if vim.env.AGOS_PR then
    table.insert(parts, "PR #" .. vim.env.AGOS_PR)
  end
  if diff.commit then
    table.insert(parts, "commit " .. diff.commit)
  end
  return #parts > 0 and (" (" .. table.concat(parts, ", ") .. ")") or ""
end

local function filetype_of(path)
  return vim.bo.filetype ~= "" and vim.bo.filetype or vim.filetype.match({ filename = path }) or ""
end

local function line_ref(path, first, last)
  return path .. "#L" .. first .. (last > first and ("-" .. last) or "")
end

function M.yank_path_with_line(modifier)
  local path, diff = file_path(modifier)
  local line = vim.fn.line(".")
  yank(line_ref(path, line, line) .. origin(diff))
end

function M.copy_as_codeblock()
  local first, last = vim.fn.line("'<"), vim.fn.line("'>")
  local lines = vim.api.nvim_buf_get_lines(0, first - 1, last, false)
  local path, diff = file_path(":.")
  local header = "```" .. filetype_of(path) .. ' filename="' .. path .. '" line=' .. first
  local text = table.concat({ header, table.concat(lines, "\n"), "```" }, "\n")
  if diff then
    text = line_ref(path, first, last) .. origin(diff) .. "\n" .. text
  end
  yank(text, "Copiadas " .. #lines .. " líneas como bloque")
end

local notes = {}
local MAX_NOTE_LINES = 40

local function add_note(first, last)
  local path, diff = file_path(":.")
  local lines = vim.api.nvim_buf_get_lines(0, first - 1, last, false)
  local filetype = filetype_of(path)
  vim.ui.input({ prompt = "Nota para el agente (" .. line_ref(path, first, last) .. "): " }, function(text)
    if not text or vim.trim(text) == "" then
      return
    end
    table.insert(notes, { path = path, first = first, last = last, lines = lines, filetype = filetype, text = text, diff = diff })
    vim.notify(#notes .. (#notes == 1 and " nota guardada" or " notas guardadas") .. ". Se envían al cerrar o con <leader>cs")
  end)
end

function M.add_note_for_line()
  local line = vim.fn.line(".")
  add_note(line, line)
end

function M.add_note_for_selection()
  add_note(vim.fn.line("'<"), vim.fn.line("'>"))
end

local function notes_message()
  local title = "Notas de revisión" .. origin(notes[1].diff) .. ". Tenlas en cuenta y dime qué propones antes de cambiar nada:"
  local blocks = { title }
  for i, note in ipairs(notes) do
    local code = vim.list_slice(note.lines, 1, MAX_NOTE_LINES)
    if #note.lines > MAX_NOTE_LINES then
      table.insert(code, "…")
    end
    table.insert(blocks, table.concat({
      i .. ". `" .. line_ref(note.path, note.first, note.last) .. "`",
      "```" .. note.filetype,
      table.concat(code, "\n"),
      "```",
      note.text,
    }, "\n"))
  end
  return table.concat(blocks, "\n\n")
end

local function worktree_for_branch(branch)
  if not branch then
    return nil
  end
  local out = vim.fn.systemlist({ "git", "worktree", "list", "--porcelain" })
  local path
  for _, line in ipairs(out) do
    path = line:match("^worktree (.+)$") or path
    if line == "branch refs/heads/" .. branch then
      return path
    end
  end
  return nil
end

local function claude_terminals()
  local out = vim.fn.system({ "hc", "ls", "--json" })
  if vim.v.shell_error ~= 0 then
    return {}
  end
  local ok, data = pcall(vim.json.decode, out)
  if not ok then
    return {}
  end
  local all = vim.tbl_filter(function(t)
    return t.agent == "claude-code" and t.state == "live"
  end, data.terminals or {})
  local function inside(dir)
    return vim.tbl_filter(function(t)
      return dir ~= nil and (t.cwd == dir or vim.startswith(t.cwd or "", dir .. "/"))
    end, all)
  end
  local near = inside(worktree_for_branch(vim.env.AGOS_PR_BRANCH))
  if #near > 0 then
    return near
  end
  local repo = inside(vim.trim(vim.fn.system({ "git", "rev-parse", "--show-toplevel" })))
  return #repo > 0 and repo or all
end

local function label(t)
  return (t.labels and t.labels.where or t.where or t.address) .. "  " .. t.address
end

local function deliver(terminal, message)
  if terminal then
    vim.fn.system({ "hc", "send", terminal.address, message })
    if vim.v.shell_error == 0 then
      notes = {}
      vim.notify("Notas enviadas a " .. label(terminal))
      return
    end
  end
  vim.fn.setreg("+", message)
  notes = {}
  vim.notify("No hay ningún Claude al que mandarlas: copiadas al portapapeles", vim.log.levels.WARN)
end

function M.send_notes(blocking)
  if #notes == 0 then
    if not blocking then
      vim.notify("No hay notas pendientes")
    end
    return
  end
  local message = notes_message()
  local terminals = claude_terminals()
  if #terminals <= 1 then
    deliver(terminals[1], message)
  elseif blocking then
    local choices = { "¿A qué Claude mando las " .. #notes .. " notas?" }
    for i, t in ipairs(terminals) do
      table.insert(choices, i .. ". " .. label(t))
    end
    deliver(terminals[vim.fn.inputlist(choices)], message)
  else
    vim.ui.select(terminals, { prompt = "¿A qué Claude mando las notas?", format_item = label }, function(choice)
      if choice then
        deliver(choice, message)
      end
    end)
  end
end

return M
