-- Autocommands
local aug = function(name) return vim.api.nvim_create_augroup("my_" .. name, { clear = true }) end

-- Highlight yanked text briefly
vim.api.nvim_create_autocmd("TextYankPost", {
  group = aug("yank"),
  callback = function() vim.hl.on_yank() end,
})

-- Linux kernel tree detection:
-- When editing C files inside a kernel source tree, switch to kernel style
-- (tabs, width 8, 100-col guide) and disable format-on-save so clang-format
-- never mangles code you'll send through checkpatch.pl.
-- (The kernel also ships .editorconfig these days; this is a belt-and-braces fallback.)
vim.api.nvim_create_autocmd("FileType", {
  group = aug("kernel_style"),
  pattern = { "c", "cpp" },
  callback = function(args)
    local root = vim.fs.root(args.buf, { "Kbuild", "Kconfig" })
    if root and (vim.uv or vim.loop).fs_stat(root .. "/MAINTAINERS") then
      local bo = vim.bo[args.buf]
      bo.expandtab = false
      bo.tabstop = 8
      bo.shiftwidth = 8
      bo.softtabstop = 8
      vim.wo.colorcolumn = "100"
      vim.b[args.buf].disable_autoformat = true -- manual <leader>f still works
    end
  end,
})

-- BitBake files: 4-space indentation (Yocto style guide)
vim.api.nvim_create_autocmd("FileType", {
  group = aug("bitbake"),
  pattern = "bitbake",
  callback = function(args)
    local bo = vim.bo[args.buf]
    bo.expandtab = true
    bo.tabstop = 4
    bo.shiftwidth = 4
  end,
})

-- Device tree / Kconfig / Makefiles want real tabs
vim.api.nvim_create_autocmd("FileType", {
  group = aug("tabs"),
  pattern = { "make", "kconfig", "dts" },
  callback = function(args)
    vim.bo[args.buf].expandtab = false
    vim.bo[args.buf].tabstop = 8
    vim.bo[args.buf].shiftwidth = 8
  end,
})

-- Jump to last cursor position when reopening a file
vim.api.nvim_create_autocmd("BufReadPost", {
  group = aug("last_pos"),
  callback = function(args)
    local mark = vim.api.nvim_buf_get_mark(args.buf, '"')
    local lcount = vim.api.nvim_buf_line_count(args.buf)
    if mark[1] > 0 and mark[1] <= lcount then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- Building from inside the editor ---------------------------------------------
-- <leader>mm runs the project's build and puts errors in the quickfix list
-- ([q / ]q to step through them). What "the build" is depends on the project:
--   Cargo.toml       cargo build        (errors parsed by the cargo compiler)
--   CMakeLists.txt   configure into build/ once, then cmake --build build
--   Makefile         make
-- CMake is always asked for compile_commands.json, which is what clangd
-- needs to understand a C or C++ project; for plain Makefile projects
-- :CompileDb records one with bear.
vim.env.CMAKE_EXPORT_COMPILE_COMMANDS = "ON"

local function project_build(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  if name == "" or vim.bo[buf].buftype ~= "" then return end
  local root = vim.fs.root(buf, { "Cargo.toml", "CMakeLists.txt", "Makefile", "makefile", "GNUmakefile" })
  if not root then return end
  local has = function(f) return (vim.uv or vim.loop).fs_stat(root .. "/" .. f) ~= nil end
  local dir = vim.fn.shellescape(root)
  if has("Cargo.toml") then
    vim.api.nvim_buf_call(buf, function() vim.cmd("silent! compiler cargo") end)
    vim.bo[buf].makeprg = "cargo build --manifest-path " .. vim.fn.shellescape(root .. "/Cargo.toml")
  elseif has("CMakeLists.txt") then
    vim.bo[buf].makeprg = "cmake --build " .. vim.fn.shellescape(root .. "/build")
    vim.b[buf].cmake_root = root
  else
    vim.bo[buf].makeprg = "make -C " .. dir
  end
  vim.b[buf].project_root = root
end

vim.api.nvim_create_autocmd("FileType", {
  group = aug("build"),
  pattern = { "c", "cpp", "rust", "cmake", "make" },
  callback = function(args) project_build(args.buf) end,
})

vim.keymap.set("n", "<leader>mm", function()
  vim.cmd("silent! wall")
  -- A CMake project that was never configured gets its build/ first.
  local root = vim.b.cmake_root
  if root and not (vim.uv or vim.loop).fs_stat(root .. "/build/CMakeCache.txt") then
    local out = vim.fn.system({ "cmake", "-S", root, "-B", root .. "/build" })
    if vim.v.shell_error ~= 0 then
      vim.notify(out, vim.log.levels.ERROR, { title = "cmake configure" })
      return
    end
    vim.cmd("silent! LspRestart clangd")
  end
  vim.cmd("make!")
  vim.cmd("botright cwindow")
end, { desc = "Build project (errors to quickfix)" })

-- Makefile projects have no compile_commands.json of their own; bear watches
-- one full build and writes it, after which clangd knows every flag.
vim.api.nvim_create_user_command("CompileDb", function()
  local root = vim.b.project_root or vim.fn.getcwd()
  vim.cmd("!cd " .. vim.fn.shellescape(root) .. " && make clean; bear -- make")
  vim.cmd("silent! LspRestart clangd")
end, { desc = "Record compile_commands.json for a Makefile project (bear)" })

-- BitBake: files the built-in detection cannot tell from plain config.
vim.filetype.add({
  extension = { bb = "bitbake", bbappend = "bitbake", bbclass = "bitbake" },
  pattern = {
    [".*/conf/.*%.conf"] = "bitbake",
    [".*/conf/.*%.inc"] = "bitbake",
    [".*/recipes%-.*/.*%.inc"] = "bitbake",
    [".*/classes.*/.*%.inc"] = "bitbake",
  },
})
vim.api.nvim_create_autocmd("FileType", {
  group = aug("bitbake_comments"),
  pattern = "bitbake",
  callback = function(args) vim.bo[args.buf].commentstring = "# %s" end,
})
