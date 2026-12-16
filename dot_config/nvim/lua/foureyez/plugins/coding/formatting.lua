return {
	"stevearc/conform.nvim",
	event = "BufWritePre",
	config = function()
		local conform = require("conform")
		conform.setup({
			formatters_by_ft = {
				lua = { "stylua" },
				python = { "isort", "black" },
				javascript = { "prettierd" },
				typescript = { "prettierd" },
				json = { "prettierd" },
				toml = { "taplo" },
				-- yaml = { "prettierd" },
				css = { "prettierd" },
				markdown = { "prettierd" },
				html = { "prettierd" },
				-- go formatting handled by lspconfig BufWritePre autocmd (organizeImports + format)
				-- proto = { "protols" }, --Default formatting not inline with work files, disabling
				rust = { "rustfmt" },
				swift = { "swift_format" },
			},
			format_on_save = function(bufnr)
				-- go is formatted by the gopls BufWritePre autocmd in lspconfig.lua
				-- odin is hand-formatted; no autoformat (neither odinfmt nor LSP fallback)
				if vim.bo[bufnr].filetype == "go" or vim.bo[bufnr].filetype == "odin" then
					return
				end
				-- These options will be passed to conform.format()
				return { timeout_ms = 500, lsp_format = "fallback" }
			end,
		})
	end,
}
