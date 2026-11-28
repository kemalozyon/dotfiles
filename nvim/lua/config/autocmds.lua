local group = vim.api.nvim_create_augroup("kemal", { clear = true })

-- Yank'lenen yeri kısa süre vurgula
vim.api.nvim_create_autocmd("TextYankPost", {
  group = group,
  callback = function() vim.hl.on_yank({ timeout = 150 }) end,
})

-- Dosyayı açınca son kaldığın satıra dön
vim.api.nvim_create_autocmd("BufReadPost", {
  group = group,
  callback = function(ev)
    local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
    local lines = vim.api.nvim_buf_line_count(ev.buf)
    if mark[1] > 0 and mark[1] <= lines then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- Terminal penceresi boyut değişince splitleri eşitle
vim.api.nvim_create_autocmd("VimResized", {
  group = group,
  command = "tabdo wincmd =",
})

-- Space r: bulunduğun dosyayı derle/çalıştır (alttaki terminalde, input da girebilirsin)
local runners = {
  cpp = function(f)
    local out = "/tmp/nvim_run_" .. vim.fn.fnamemodify(f, ":t:r")
    return string.format("g++ -std=c++20 -O2 -Wall -Wextra %s -o %s && %s",
      vim.fn.shellescape(f), out, out)
  end,
  c = function(f)
    local out = "/tmp/nvim_run_" .. vim.fn.fnamemodify(f, ":t:r")
    return string.format("cc -O2 -Wall %s -o %s && %s", vim.fn.shellescape(f), out, out)
  end,
  python = function(f) return "python3 " .. vim.fn.shellescape(f) end,
}
vim.api.nvim_create_autocmd("FileType", {
  group = group,
  pattern = vim.tbl_keys(runners),
  callback = function(ev)
    vim.keymap.set("n", "<leader>r", function()
      vim.cmd("silent write")
      local cmd = runners[vim.bo[ev.buf].filetype](vim.api.nvim_buf_get_name(ev.buf))
      Snacks.terminal(cmd, { auto_close = false, win = { position = "bottom", height = 0.35 } })
    end, { buffer = ev.buf, desc = "Derle ve çalıştır" })
  end,
})
