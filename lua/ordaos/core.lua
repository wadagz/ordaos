local M = {}

---Split function
---@param str string String to split.
---@param delimiter string Delimiter to use for splitting.
---@return table { } Table with the string splitted.
function M.split(str, delimiter)
    local result = {}
    for match in string.gmatch(str, "([^" .. delimiter .. "]+)") do
        table.insert(result, match)
    end
    return result
end

---Creates a new note with the current date and the given title.
---@param opts table
function M.create_note(opts)
  local output = vim.fn.system({'ordaos', '--inside-editor', opts.fargs[1]})

  local path, ref = unpack(M.split(output, '|'))

  if ref ~= nil then
    local bufnr = vim.api.nvim_get_current_buf()

    local row, _ = unpack(vim.api.nvim_win_get_cursor(0))

    vim.api.nvim_buf_set_lines(bufnr, row, row, false, { '[['..ref..']]' })
  end

  vim.cmd('edit '..path)
end

return M
