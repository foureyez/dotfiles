vim.api.nvim_create_autocmd("FileType", {
	callback = function()
		-- Start treesitter for any filetype with an installed parser
		pcall(vim.treesitter.start)
	end,
})
