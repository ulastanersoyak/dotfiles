-- the start screen: the face from the wallpaper as text, and a short menu.
-- shown only when neovim is opened with no file and nothing piped in. no
-- plugin; the buffer goes away as soon as anything else is opened.
local M = {}

-- wallpaper/merc.png, cut to the face and dithered into braille dots
local art = vim.split([[
⠀⠀⠀⠀⠀⡀⢀⢀⠀⡀⠀⠀⠀⠀⠀⠀⠀⠀⠠⠀⠄⠂⡀⠂⠄⡀⢂⠠⠀⠂⠀⠀⠀⠀⠀⠀⡀⠀⡀⢀⠀⠄⠠⠀⠄⡀⠀⠀⠀⠀
⠀⠠⠨⠠⠡⢐⠄⠂⠐⢀⠡⠈⠠⠈⠀⠈⢀⠈⠀⠈⠄⠁⠄⡁⢂⠠⠀⡂⠁⠈⠀⠈⡀⠈⡀⠡⠐⠐⡀⠂⠌⠄⠅⠨⢀⠄⠂⡁⢀⠁
⠠⠡⠑⠨⠐⠁⠀⠌⠐⠀⠄⠂⢁⠠⠁⡈⢀⠀⡀⠁⠈⢐⠀⡂⢂⠠⠁⠄⠠⠈⠀⠁⢀⠂⠄⠅⡈⠄⠐⡈⠀⠅⠌⡈⠠⠠⠁⡂⠄⡂
⠐⠀⠅⠡⢈⠀⠂⡈⢄⠡⠀⠅⠄⠂⠄⢐⠀⡂⠀⡀⠁⡀⢐⠀⡂⠐⡈⠀⠠⠐⠈⢀⠂⠌⠈⢀⠐⠠⢁⠐⡀⠈⢐⠀⠅⠂⠡⠀⠂⡂
⠀⢁⠨⢐⠠⠐⠐⢌⠢⢊⠀⠌⢔⠡⡁⡂⡂⠔⢀⠠⠀⠐⡀⠂⠄⢁⠠⠐⠀⠠⠐⢐⠨⠠⠁⠠⠨⢐⠠⡂⠄⠐⠠⡈⠄⠡⢁⠌⢀⠐
⠀⠄⡢⡑⡌⠀⢈⣆⢧⡕⠄⣳⢵⣪⡢⡑⡌⡂⢐⠀⠄⠁⡀⠌⠠⠀⠠⠀⠂⠢⠐⡐⡨⢐⢁⠠⣱⣰⡱⣜⣄⠂⢐⠆⡅⡣⡡⡢⠀⠌
⠄⠨⡢⣓⣗⠌⢐⣽⣳⢽⠀⡯⣗⢷⢽⡸⡨⠀⢂⠅⠂⠠⠀⠄⡕⡅⡂⠄⠁⢑⠐⡐⢌⢜⡲⡘⣞⡮⡯⣗⢷⡀⢼⡣⡯⣺⢸⠨⠀⣊
⢌⠀⣞⣞⡾⣵⡺⣾⢾⣽⣂⡿⡽⡽⡽⡺⠀⠐⡐⡁⢈⠀⡂⠅⡎⡎⡪⡀⠂⠠⠈⠄⢃⢲⢽⣝⣗⡯⣿⣽⣽⣦⢯⣺⣝⢷⣝⢄⢞⣜
⢪⢂⢷⢯⣯⣷⣿⣿⣿⣯⣷⣻⣝⠙⠙⠀⠄⠁⠄⠠⠀⡐⢐⠨⡪⡎⠆⢊⠢⡐⠀⠂⢑⢌⠓⣟⣟⣿⣿⣽⣿⣽⣟⣞⣾⡽⡮⡪⡧⡣
⠁⢇⠝⡝⡾⣳⣟⣗⡯⡞⠌⠄⠒⠉⡀⢁⠀⡁⠐⠠⢈⢤⣰⢴⣳⢯⡷⡦⣈⠄⠐⠈⡀⠑⠑⠤⠑⠳⢳⢯⣟⣯⢿⣟⡯⣯⢯⢟⠉⠄
⢦⢄⡁⠃⡈⢀⢁⠈⢀⠠⠁⠄⠁⠄⠠⠀⠄⡀⠲⠻⢷⣿⣽⣽⡽⡽⣞⣯⣟⣾⢬⢀⠠⠈⠀⠄⠈⠌⢂⠡⢑⠙⠙⢊⠉⡈⠁⠄⢂⢐
⣷⣵⣹⢢⢢⢀⠠⠂⠠⠀⡐⠀⡁⠐⡀⠂⡁⢀⢐⠠⠠⠐⠸⣝⣿⣿⣿⠏⠇⢃⠁⡀⠄⠂⠁⠄⢁⠐⠀⠄⢀⠁⡈⢀⠠⠀⢌⢨⢢⢱
⣿⣿⣿⣿⣮⣳⢷⣯⡦⡅⠄⠂⡀⠂⠄⢁⢐⢐⠐⡈⠔⠡⠡⡈⡙⠝⠙⡁⠌⡐⡨⡐⡐⠨⠀⢂⠠⠐⠈⡀⠄⠠⠀⠄⡰⡸⣸⣼⣽⣿
⣿⣿⣿⣾⣺⣿⣿⡾⣽⢺⢌⠠⠀⠌⠠⡁⡂⡂⠍⡫⠨⡈⡂⡂⡊⡊⠔⡐⠡⡨⡊⡊⠄⢅⢑⠀⠄⠂⠐⢀⠐⣀⢕⣜⣼⣾⣿⣿⣻⣞
⣿⣿⣿⣯⣿⡿⣿⡿⣯⡳⣝⠄⠐⠈⡀⡢⢂⠢⡁⠌⡐⡐⡐⡐⡈⠄⠊⠌⡊⠔⠈⠨⡈⡂⠢⠑⠀⠌⠀⢂⢠⣪⣾⣿⣿⣿⣿⣳⣿⣺
⣿⣿⣿⣿⣿⣿⣿⣿⡿⣝⢎⢧⠈⠠⡀⢐⢐⠡⢂⠀⡂⡢⢂⢊⠄⠀⢅⠣⡨⠀⠌⡐⠌⠔⡡⠡⢈⠀⠅⢀⢷⡽⣯⣿⣿⡿⣷⣿⣾⣽
⣿⣿⣿⣿⣿⣿⣿⣿⣻⢮⡫⡞⡆⢸⡂⢐⠠⡡⢑⠨⢐⠨⢂⢢⢂⢁⠢⡑⠔⢈⠠⢊⠌⢌⠐⢌⠠⢀⢇⢼⢽⢯⣟⣯⣿⣟⣿⣻⣿⣿
⣿⣿⣿⣿⣿⣿⢿⣽⡯⣟⢮⢳⡣⡀⠡⢐⠐⢌⠢⡡⡑⢌⠢⡑⡐⢔⠱⡨⠪⡐⢌⠢⡁⠄⠡⠁⠠⢨⡯⡯⡯⡯⣟⣾⣳⢿⣽⣿⣿⣿
⣿⣿⣿⣿⢿⣻⣟⢷⡻⡽⡹⡕⢝⠄⠐⠀⠅⢡⠑⡄⡄⣁⢨⢀⢌⢠⢁⢄⢡⢨⢂⢅⢰⠀⠅⡨⠀⢽⡽⣽⢽⣫⢷⡽⡺⣯⢿⣿⣿⣿]], "\n")

local function pick(name)
  return function() require("telescope.builtin")[name]() end
end

local menu = {
  { "f", "find file", pick("find_files") },
  { "r", "recent files", pick("oldfiles") },
  { "g", "search in files", pick("live_grep") },
  { "n", "new file", function() vim.cmd.enew() end },
  { "p", "plugins", function() vim.cmd("Lazy") end },
  { "q", "quit", function() vim.cmd.qa() end },
}

local ns = vim.api.nvim_create_namespace("merc_start")

local function draw(buf, win)
  local width = vim.api.nvim_win_get_width(win)
  local height = vim.api.nvim_win_get_height(win)
  local art_width = vim.fn.strdisplaywidth(art[1])
  local with_art = width >= art_width + 4 and height >= #art + #menu + 4

  local lines, marks = {}, {}
  local function centred(text, w)
    return string.rep(" ", math.max(0, math.floor((width - w) / 2))) .. text
  end
  if with_art then
    for _, row in ipairs(art) do
      lines[#lines + 1] = centred(row, art_width)
      marks[#marks + 1] = { #lines - 1, 0, -1, "MercStartArt" }
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = ""
  end
  local entry_width = 22
  for _, item in ipairs(menu) do
    local pad = centred("", entry_width)
    lines[#lines + 1] = pad .. item[1] .. "   " .. item[2]
    marks[#marks + 1] = { #lines - 1, #pad, #pad + 1, "MercStartKey" }
    marks[#marks + 1] = { #lines - 1, #pad + 1, -1, "MercStartText" }
  end
  local top = math.max(0, math.floor((height - #lines) / 2))
  for _ = 1, top do table.insert(lines, 1, "") end
  -- rest the cursor on the first key of the menu
  local first = #lines - #menu + 1
  local col = #centred("", entry_width)

  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for _, m in ipairs(marks) do
    local row = m[1] + top
    vim.api.nvim_buf_set_extmark(buf, ns, row, m[2], {
      end_col = m[3] == -1 and #lines[row + 1] or m[3],
      hl_group = m[4],
    })
  end
  pcall(vim.api.nvim_win_set_cursor, win, { first, col })
end

function M.open()
  if #vim.api.nvim_list_uis() == 0 then return end
  if vim.fn.argc() > 0 or vim.fn.line2byte("$") ~= -1 or vim.bo.filetype ~= "" then return end

  vim.api.nvim_set_hl(0, "MercStartArt", { link = "String", default = true })
  vim.api.nvim_set_hl(0, "MercStartKey", { link = "Title", default = true })
  vim.api.nvim_set_hl(0, "MercStartText", { link = "Comment", default = true })

  local buf = vim.api.nvim_get_current_buf()
  local win = vim.api.nvim_get_current_win()
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.bo[buf].buflisted = false
  vim.bo[buf].filetype = "mercstart"
  for name, value in pairs({
    number = false, relativenumber = false, cursorline = false, list = false,
    signcolumn = "no", foldcolumn = "0", colorcolumn = "", statuscolumn = "", spell = false,
    fillchars = "eob: ",
  }) do
    vim.api.nvim_set_option_value(name, value, { win = win, scope = "local" })
  end

  for _, item in ipairs(menu) do
    vim.keymap.set("n", item[1], item[3], { buffer = buf, nowait = true, silent = true })
  end
  draw(buf, win)

  vim.api.nvim_create_autocmd({ "VimResized", "WinResized" }, {
    buffer = buf,
    callback = function()
      if vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_buf(win) == buf then draw(buf, win) end
    end,
  })
end

function M.setup()
  vim.api.nvim_create_autocmd("VimEnter", {
    once = true,
    callback = function()
      -- nothing when text is piped in (nvim -) or a session is being restored
      if vim.fn.argc() == 0 and not vim.g.merc_stdin then M.open() end
    end,
  })
  vim.api.nvim_create_autocmd("StdinReadPre", { once = true, callback = function() vim.g.merc_stdin = true end })
end

return M
