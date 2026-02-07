local tasks_functions = require('ordaos.task-lists')
local list = require('ordaos.numeric-lists')

local M = {}

M.setup = function()
  vim.api.nvim_create_user_command('Ordaos', tasks_functions.create_note, { nargs = 1 })

  vim.api.nvim_create_autocmd('FileType', {
    pattern = 'markdown',
    callback = function()
      vim.keymap.set('n', '<leader>x', tasks_functions.toggle_task, { silent = true })
      vim.keymap.set('n', 'o', tasks_functions.continue_list_below, { buffer = true, noremap = true })
      vim.keymap.set('n', 'O', tasks_functions.continue_list_above, { buffer = true, noremap = true })
      vim.keymap.set('i', '<CR>', tasks_functions.continue_list_insert_mode, { buffer = true, noremap = true })
      vim.keymap.set('n', '<leader>nn', ':Ordaos ', { silent = false })
      vim.keymap.set('n', '<leader>nt', tasks_functions.new_task, { silent = true, noremap = true, buffer = true })
      vim.keymap.set('n', '<leader>t', list.test, { noremap = true, buffer = true})
    end,
  })
end

return M
