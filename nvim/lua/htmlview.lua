-- htmlview.lua: view HTML files rendered as text, via w3m.
--   <leader>hv / :HtmlView     rendered preview in a right split; refreshes on save
--   <leader>hw / :HtmlBrowse   interactive w3m (follow links, etc.) in a terminal split
local M = {}

local preview = {} -- source bufnr -> preview bufnr

local function render(src, out)
	local file = vim.api.nvim_buf_get_name(src)
	local win = vim.fn.bufwinid(out)
	local cols = win ~= -1 and vim.api.nvim_win_get_width(win) - 1 or 80
	local lines = vim.fn.systemlist({ "w3m", "-dump", "-T", "text/html", "-cols", tostring(cols), file })
	vim.bo[out].modifiable = true
	vim.api.nvim_buf_set_lines(out, 0, -1, false, lines)
	vim.bo[out].modifiable = false
end

local function need_w3m()
	if vim.fn.executable("w3m") == 0 then
		vim.notify("htmlview: w3m not found (sudo dnf install w3m)", vim.log.levels.ERROR)
		return false
	end
	return true
end

function M.view()
	if not need_w3m() then return end
	local src = vim.api.nvim_get_current_buf()
	local out = preview[src]
	if out and vim.api.nvim_buf_is_valid(out) then
		local win = vim.fn.bufwinid(out)
		if win ~= -1 then -- toggle off
			vim.api.nvim_win_close(win, true)
			return
		end
	else
		out = vim.api.nvim_create_buf(false, true)
		vim.bo[out].bufhidden = "hide"
		vim.bo[out].filetype = "htmlview"
		vim.api.nvim_buf_set_name(out, "htmlview://" .. vim.fn.expand("%:t"))
		preview[src] = out
		vim.api.nvim_create_autocmd("BufWritePost", {
			buffer = src,
			callback = function()
				if vim.api.nvim_buf_is_valid(out) then render(src, out) end
			end,
		})
	end
	local cur = vim.api.nvim_get_current_win()
	vim.cmd("botright vsplit")
	vim.api.nvim_win_set_buf(0, out)
	vim.wo.wrap, vim.wo.number, vim.wo.relativenumber = true, false, false
	render(src, out)
	vim.api.nvim_set_current_win(cur)
end

function M.browse()
	if not need_w3m() then return end
	local file = vim.fn.expand("%:p")
	vim.cmd("botright vsplit")
	vim.cmd.terminal({ args = { "w3m " .. vim.fn.shellescape(file) } })
	vim.cmd.startinsert()
end

function M.setup()
	vim.api.nvim_create_user_command("HtmlView", M.view, { desc = "Toggle rendered HTML preview" })
	vim.api.nvim_create_user_command("HtmlBrowse", M.browse, { desc = "Open file in w3m" })
	vim.api.nvim_create_autocmd("FileType", {
		pattern = { "html", "xhtml" },
		callback = function(ev)
			vim.keymap.set("n", "<leader>hv", M.view, { buffer = ev.buf, desc = "HTML preview (toggle)" })
			vim.keymap.set("n", "<leader>hw", M.browse, { buffer = ev.buf, desc = "HTML browse in w3m" })
		end,
	})
end

return M
