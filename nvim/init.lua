-- init.lua: ~/.config/nvim is a link to this directory (see install.sh).
-- Entry point. Requires Neovim >= 0.11.

vim.g.mapleader = " "
vim.g.maplocalleader = " "

require("options")
require("keymaps")
require("autocmds")
require("start").setup()
require("htmlview").setup()

-- Bootstrap lazy.nvim (plugin manager)
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
	local out = vim.fn.system({
		"git",
		"clone",
		"--filter=blob:none",
		"--branch=stable",
		"https://github.com/folke/lazy.nvim.git",
		lazypath,
	})
	if vim.v.shell_error ~= 0 then
		vim.api.nvim_echo({
			{ "Failed to clone lazy.nvim:\n", "ErrorMsg" },
			{ out, "WarningMsg" },
		}, true, {})
		vim.fn.getchar()
		os.exit(1)
	end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
	spec = { { import = "plugins" } },
	change_detection = { notify = false },
})

-- Colours: the merc scheme (colors/merc.lua, rendered from palette.toml)
-- inside the merc session and wherever no pywal palette exists; the old
-- pywal look everywhere else.
if vim.env.MERC_ROOT or vim.fn.filereadable(vim.fn.expand("~/.cache/wal/colors.json")) == 0 then
	pcall(vim.cmd.colorscheme, "merc")
end
