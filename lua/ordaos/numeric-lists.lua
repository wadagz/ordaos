local M = {}

---Determines if the current line is an element from a numeric list.
---@return boolean whether it is or not.
---@return integer | nil the starting position of the number or nil.
---@return integer | nil the ending position of the number or nil.
function M.is_element_from_numeric_list()
  local current_line = vim.api.nvim_get_current_line()
  local start_pos, end_pos = current_line:find("%d+%.")

  if start_pos == nil then
    return false, nil, nil
  end

  for i = 1, start_pos do
    if current_line:sub(i, i):match("%a") then
      return false, nil, nil
    end
  end

  return true, start_pos, end_pos
end

function M.autoincrement_numeric_list_element(start_pos, end_pos)
  local current_line = vim.api.nvim_get_current_line()
  local list_index = current_line:sub(start_pos, end_pos - 1)
  local new_line = current_line:sub(1, start_pos - 1) .. (list_index + 1) .. '. '

  vim.cmd("normal! o") -- insert line below
  vim.api.nvim_put({ new_line }, "c", true, true)
  vim.cmd("startinsert")
  -- Goes to the end of the line
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<C-o>$", true, false, true), "i", false)
end

function M.test()
  local is_element, start_pos, end_pos = M.is_element_from_numeric_list()
  if is_element == nil then
    return
  end
  M.autoincrement_numeric_list_element(start_pos, end_pos)
end

return M

