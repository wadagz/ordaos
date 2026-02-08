---@return TSNode | nil
local function is_list_item()
  local node = vim.treesitter.get_node()

  while node do
    if node:type() == "list_item" then
      break
    end
    node = node:parent()
  end

  if not node then
    return nil
  end

  return node
end

---@param list_item_node TSNode
---@return TSNode | nil
local function has_task_marker_child(list_item_node)
  local query = vim.treesitter.query.parse('markdown', [[
    ; query
    [(task_list_marker_unchecked) (task_list_marker_checked)] @task_marker
  ]])

  local task_node = nil

  -- Theoretically, only one task marker node at a time can be child of a list_item node,
  -- so upon first match stop iterating.
  for _, node in query:iter_captures(list_item_node, vim.api.nvim_get_current_buf()) do
    task_node = node
    break;
  end

  return task_node
end

---@param task_marker_node TSNode
local function toggle_task_replace_text(task_marker_node)
  local type = task_marker_node:type()
  local start_row, start_col, end_row, end_col = task_marker_node:range()
  local text_replacement = ''

  if type == 'task_list_marker_unchecked' then
    text_replacement = 'x'
  elseif 'task_list_marker_checked' then
    text_replacement = ' '
  end

  vim.api.nvim_buf_set_text(
    vim.api.nvim_get_current_buf(),
    start_row,
    start_col + 1,
    end_row,
    end_col - 1,
    { text_replacement }
  )
end

local function toggle_task()
  local list_item_node = is_list_item()

  if not list_item_node then
    return
  end

  local task_node = has_task_marker_child(list_item_node)
  if task_node then
    toggle_task_replace_text(task_node)
  end
end

---@param list_item_node TSNode
---@return TSNode | nil
local function get_list_marker_node(list_item_node)
  local query = vim.treesitter.query.parse('markdown', [[
    ; query
    [(list_marker_minus) (list_marker_plus) (list_marker_star) (list_marker_dot)] @list_marker
  ]])

  local list_marker_node = nil

  for _, node in query:iter_captures(list_item_node, vim.api.nvim_get_current_buf()) do
    list_marker_node = node
    break;
  end

  return list_marker_node
end

---Finds any integer number inside the provided string
---and updates its value by adding the value provided.
---@param input_string string
---@param value integer
---@return string
local function update_numbers(input_string, value)
  local result = input_string:gsub("%d+", function(number)
    return tonumber(number) + value
  end)

  return result
end

---Updates numbers for the affected dot markers in a numbered list and returns
---the corresponding dot marker text for the new dot marker to insert.
---@param list_item_node TSNode
---@param operation 'insert_above' | 'insert_below' | 'remove'
---@return string list_marker_dot_text Dot marker text with updated number if operation was insertion.
local function update_ordered_list_numbers(list_item_node, operation)
  local curr_list_marker_dot_node = list_item_node:child(0)
  local s_r, _, e_r, e_c = curr_list_marker_dot_node:range()
  local curr_dot_marker_text = vim.api.nvim_buf_get_text(
    vim.api.nvim_get_current_buf(),
    s_r,
    0,
    e_r,
    e_c,
    {}
  )[1]

  local new_dot_marker_text = ''
  if operation == 'insert_below' then
    new_dot_marker_text = update_numbers(curr_dot_marker_text, 1)
  elseif operation == 'insert_above' then
    new_dot_marker_text = curr_dot_marker_text
    curr_dot_marker_text = update_numbers(curr_dot_marker_text, 1)
  end

  local node = nil
  if operation == 'insert_below' then
    node = list_item_node:next_sibling()
  elseif operation == 'insert_above' then
    node = list_item_node
  elseif operation == 'remove' then
    node = list_item_node:next_sibling()
  end

  while node do
    local list_marker_dot_node = node:child(0)
    local start_row, start_col, end_row, end_col = list_marker_dot_node:range()
    local dot_marker_text = vim.api.nvim_buf_get_text(
      0,
      start_row,
      0,
      end_row,
      end_col,
      {}
    )[1]

    if operation == 'insert_below' or operation == 'insert_above' then
      dot_marker_text = update_numbers(dot_marker_text, 1)
    elseif operation == 'remove' then
      dot_marker_text = update_numbers(dot_marker_text, -1)
    end

    vim.api.nvim_buf_set_text(
      0,
      start_row,
      start_col,
      end_row,
      end_col,
      { dot_marker_text }
    )

    node = node:next_sibling()
  end

  return new_dot_marker_text
end

---@param direction 'insert_above' | 'insert_below'
---@return boolean
local function insert_new_list_item(direction)
  local list_item_node = is_list_item()

  if not list_item_node then
    return false
  end

  local list_marker_node = get_list_marker_node(list_item_node)

  if not list_marker_node then
    return false
  end


  local start_row, _, end_row, end_col = list_marker_node:range()

  local list_marker_text = vim.api.nvim_buf_get_text(
    vim.api.nvim_get_current_buf(),
    start_row,
    0,
    end_row,
    end_col,
    {}
  )[1]

  if list_marker_node:type() == 'list_marker_dot' then
    list_marker_text = update_ordered_list_numbers(list_item_node, direction)
  end

  local task_marker_node = has_task_marker_child(list_item_node)
  if task_marker_node then
    list_marker_text = list_marker_text .. '[ ]' .. ' '
  end

  list_marker_text = list_marker_text .. ' '

  if direction == 'insert_above' then
    vim.cmd("normal! O")
  else
    vim.cmd("normal! o")
  end

  vim.api.nvim_paste(list_marker_text, false, -1)
  vim.cmd('normal $')
  vim.cmd('startinsert')

  return true
end

local function insert_new_list_item_above()
  local success = insert_new_list_item('insert_above')
  if not success then
    vim.cmd('normal! O')
    vim.cmd('startinsert')
  end
end

local function insert_new_list_item_below()
  local success = insert_new_list_item('insert_below')
  if not success then
    vim.cmd('normal! o')
    vim.cmd('startinsert')
  end
end

local function remove_element_from_ordered_list()
  local list_item_node = is_list_item()
  if not list_item_node then
    vim.cmd('delete')
    return
  end
  update_ordered_list_numbers(list_item_node, 'remove')
  vim.cmd('delete')
end

vim.keymap.set('n', '<leader>a', ':source /home/wada/projects/ordaos/lua/ordaos/task-lists.lua<CR>', { noremap = true, buffer = false})
vim.keymap.set('n', '<leader>x', toggle_task, { noremap = true, buffer = true})
vim.keymap.set('n', 'o', insert_new_list_item_below, { noremap = true, buffer = true})
vim.keymap.set('n', 'O', insert_new_list_item_above, { noremap = true, buffer = true})
vim.keymap.set('n', 'dd', remove_element_from_ordered_list, { noremap = true, buffer = true})
