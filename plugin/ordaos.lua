if _G.OrdaosLoaded then
    return
end

_G.OrdaosLoaded = true

vim.keymap.set('n', '<leader>nn', ':Ordaos ', { silent = false })
