local core_functions = require('ordaos.core')
local lists = require('ordaos.lists')

local M = {}

M.setup = function()
  vim.api.nvim_create_user_command('Ordaos', core_functions.create_note, { nargs = 1 })

  vim.api.nvim_create_autocmd('FileType', {
    pattern = 'markdown',
    callback = function()
      vim.keymap.set('n', '<leader>x', lists.toggle_task, { noremap = true, buffer = true})
      vim.keymap.set('n', 'o', lists.insert_new_list_item_below, { noremap = true, buffer = true})
      vim.keymap.set('n', 'O', lists.insert_new_list_item_above, { noremap = true, buffer = true})
      vim.keymap.set('n', 'dd', lists.remove_element_from_ordered_list, { noremap = true, buffer = true})
    end,
  })
end

return M
