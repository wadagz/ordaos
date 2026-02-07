local M = {}

---@enum taskStates
M.task_states = {
  TODO = "todo",
  DONE = "done",
  WONT = "wont",
}

---@enum taskStateSymbols
M.task_state_symbols = {
  TODO = " ",
  DONE = "x",
  WONT = "!"
}

---Split function
---@param str string String to split.
---@param delimiter string Delimiter to use for splitting.
---@return table Table with the string splitted.
function M.split(str, delimiter)
    local result = {}
    for match in string.gmatch(str, "([^" .. delimiter .. "]+)") do
        table.insert(result, match)
    end
    return result
end

---Create note function
---Creates a new note with the current date and the title given.
---@param opts table
function M.create_note(opts)
  local output = vim.fn.system({'zet', '--inside-editor', opts.fargs[1]})

  local path, ref = unpack(M.split(output, '|'))

  if ref ~= nil then
    -- Get the current buffer
    local bufnr = vim.api.nvim_get_current_buf()

    -- Get the current cursor position
    local row, _ = unpack(vim.api.nvim_win_get_cursor(0))

    -- Insert the variable's content after the current line
    vim.api.nvim_buf_set_lines(bufnr, row, row, false, { '[['..ref..']]' })
  end

  vim.cmd('edit '..path)
end

---Determines if brackets for todo tasks are at the start of line
---before any word.
---@return boolean, integer|nil, integer|nil true or false and the brackets positions.
function M.is_task()
  local current_line = vim.api.nvim_get_current_line()

  local bracket_pos = string.find(current_line, '%[')

  if bracket_pos == nil then
    return false, nil, nil
  end

  local substring = string.sub(current_line, 1, bracket_pos)

  -- Check if there are letters before the bracket.
  -- If so return false and nil.
  for i = 1, #substring do
    local char = substring:sub(i, i)
    if char:match("%a") then
      return false, nil, nil
    end
  end

  local end_bracket_pos = string.find(current_line, '%]')

  if end_bracket_pos == nil then
    return false, nil, nil
  -- If there are more that 2 characters between brackets then is not a task.
  elseif end_bracket_pos - bracket_pos > 2 then
    return false, nil, nil
  end

  -- Return true and the position of the bracket.
  return true, bracket_pos, end_bracket_pos
end

---Determines the current state of the task.
---@param brackets_string string brackets string for the task
---@return taskStates
function M.task_state(brackets_string)
  for i = 2, #brackets_string do
    local char = brackets_string:sub(i, i)
    if char == ']' then
      return M.task_states.TODO
    elseif char == M.task_state_symbols.DONE then
      return M.task_states.DONE
    elseif char == M.task_state_symbols.WONT then
      return M.task_states.WONT
    end
  end
  return M.task_states.TODO
end

---Set task in current line as the state given.
---Generates a new string for the current line with the new task state.
---@param startPos integer
---@param endPos integer
---@param state taskStates
---@return string
function M.set_task_status(startPos, endPos, state)
  local curr_line = vim.api.nvim_get_current_line()
  local before_brackets -- string | nil
  local after_brackets -- string | nil
  local new_bracket -- string
  local result = "" -- string

  -- Checks if there is characters before the brackets.
  if startPos > 1 then
    before_brackets = curr_line:sub(1, startPos - 1)
  else
    before_brackets = nil
  end

  -- Checks if there is characters after the brackets.
  if endPos ~= curr_line:len() then
    after_brackets = curr_line:sub(endPos + 1)
  else
    after_brackets = nil
  end

  if state == M.task_states.DONE then
    new_bracket = "[".. M.task_state_symbols.DONE .."]"
  elseif state == M.task_states.TODO then
    new_bracket = "[".. M.task_state_symbols.TODO .. "]"
  else
    new_bracket = "[".. M.task_state_symbols.WONT .. "]"
  end

  -- Generates the new string.
  if before_brackets then result = result .. before_brackets end
  result = result .. new_bracket
  if after_brackets then result = result .. after_brackets end

  return result
end

function M.toggle_task()
local is_a_task, start_pos, end_pos = M.is_task()
  if not is_a_task then
    return
  end

  ---@diagnostic disable-next-line: param-type-mismatch
  local curr_state = M.task_state(vim.api.nvim_get_current_line():sub(start_pos, end_pos))
  -- print(curr_state)

  local resulting_string

  ---@diagnostic disable-next-line 
  if curr_state == M.task_states.TODO then resulting_string = M.set_task_status(start_pos, end_pos, M.task_states.DONE)
  ---@diagnostic disable-next-line 
  elseif curr_state == M.task_states.DONE then resulting_string = M.set_task_status(start_pos, end_pos, M.task_states.TODO)
  elseif curr_state == M.task_states.WONT then return end
  -- print(resulting_string)

  -- Get the current buffer
  local bufnr = vim.api.nvim_get_current_buf()

  -- Get the current cursor position
  local row, _ = unpack(vim.api.nvim_win_get_cursor(0))

  -- Insert the variable's content after the current line
  vim.api.nvim_buf_set_lines(bufnr, row-1, row, false, { resulting_string })
end

---Determines if the current line is an element from a list.
---Considers a line an element of a list if the first non blank character
---is a bullet point symbol: '-', '+' or '*'.
---@return boolean if the current line is an element from a list.
---@return nil the position of the bullet point in the line.
function M.is_bullet_point()
  local current_line = vim.api.nvim_get_current_line()
  local bullet_point_pos = current_line:find("[-*+]", 1)

  if bullet_point_pos == nil then
    return false, nil
  end

  -- Checks that there are no non blank characters before the bullet point.
  for i = 1, bullet_point_pos - 1 do
    local char = current_line:sub(i, i)
    if char ~= " " then
      return false, nil
    end
  end

  return true, bullet_point_pos
end

---Continue list above or below current line.
---@alias Direction "above" | "below"
---@param direction Direction
function M.continue_list(direction)
  local is_a_task, start_pos, _ = M.is_task()
  local is_a_list_element, bullet_point_pos = M.is_bullet_point()
  local new_line

  if is_a_task then
    -- Removes symbol and replaces it for a space " "
    new_line = vim.api.nvim_get_current_line():sub(1, start_pos) .. " ] "
  elseif is_a_list_element then
    new_line = vim.api.nvim_get_current_line():sub(1, bullet_point_pos) .. " "
  end

  if direction == "above" then
    vim.cmd("normal! O") -- insert line above
  else
    vim.cmd("normal! o") -- insert line below
  end

  if is_a_task or is_a_list_element then
    if direction == "above" then
      vim.api.nvim_put({ new_line }, "c", true, true)
    else
      vim.api.nvim_put({ new_line }, "c", false, true)
    end
  end

  vim.cmd("startinsert")
  -- Goes to the end of the line
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<C-o>$", true, false, true), "i", false)
end

function M.continue_list_above()
    M.continue_list("above")
end

function M.continue_list_below()
  M.continue_list("below")
end

---Continues the list by pressing Enter in insert mode.
function M.continue_list_insert_mode()
  local current_line = vim.api.nvim_get_current_line()
  local _, col = unpack(vim.api.nvim_win_get_cursor(0))

  -- Do it only if cursor is at the end of line.
  if col < current_line:len() then
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<CR>", true, false, true), "n", false)
    return
  end

  M.continue_list("below")
end

function M.new_task()
  local task = "- [ ]  "
  vim.api.nvim_put({ task }, "c", true, true)
  vim.cmd('startinsert')
end

return M

