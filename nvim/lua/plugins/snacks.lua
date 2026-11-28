-- snacks.nvim tek başına: dosya bulucu, explorer, dashboard, lazygit,
-- bildirimler, indent çizgileri. Eskiden telescope + neo-tree + lazygit.nvim'di.

-- Dashboard başlığı. Snacks her satırı ayrı ayrı ortalıyor; L harfi yüzünden
-- üst 4 satır alttakilerden 5 sütun kısa olduğu için sağa kayıyordu. Bütün
-- satırları en uzununun genişliğine boşlukla tamamlıyoruz (dosyaya sondaki
-- boşluk yazmıyoruz, editörler onu siliyor).
local function banner(lines)
  local width = 0
  for _, line in ipairs(lines) do width = math.max(width, vim.api.nvim_strwidth(line)) end
  for i, line in ipairs(lines) do lines[i] = line .. (" "):rep(width - vim.api.nvim_strwidth(line)) end
  return table.concat(lines, "\n")
end

return {
  "folke/snacks.nvim",
  priority = 1000,
  lazy = false,
  opts = {
    bigfile = { enabled = true },
    dashboard = {
      enabled = true,
      preset = {
        header = banner({
          "██╗  ██╗███████╗███╗   ███╗ █████╗ ██╗",
          "██║ ██╔╝██╔════╝████╗ ████║██╔══██╗██║",
          "█████╔╝ █████╗  ██╔████╔██║███████║██║",
          "██╔═██╗ ██╔══╝  ██║╚██╔╝██║██╔══██║██║",
          "██║  ██╗███████╗██║ ╚═╝ ██║██║  ██║███████╗",
          "╚═╝  ╚═╝╚══════╝╚═╝     ╚═╝╚═╝  ╚═╝╚══════╝",
        }),
      },
    },
    explorer = { enabled = true },
    image = { enabled = true }, -- notebook grafikleri (Ghostty + tmux allow-passthrough)
    indent = { enabled = true },
    input = { enabled = true },
    lazygit = { enabled = true },
    notifier = { enabled = true, timeout = 3000 },
    picker = {
      enabled = true,
      sources = { files = { hidden = true }, grep = { hidden = true }, explorer = { hidden = true } },
    },
    quickfile = { enabled = true },
    scope = { enabled = true },
    statuscolumn = { enabled = true },
    words = { enabled = true },
  },
  keys = {
    -- Bul
    { "<leader><space>", function() Snacks.picker.smart() end, desc = "Akıllı dosya bul" },
    { "<leader>ff", function() Snacks.picker.files() end, desc = "Dosyalar" },
    { "<leader>fg", function() Snacks.picker.grep() end, desc = "Projede ara (grep)" },
    { "<leader>fw", function() Snacks.picker.grep_word() end, desc = "İmleçteki kelimeyi ara", mode = { "n", "x" } },
    { "<leader>fb", function() Snacks.picker.buffers() end, desc = "Bufferlar" },
    { "<leader>fr", function() Snacks.picker.recent() end, desc = "Son dosyalar" },
    { "<leader>fh", function() Snacks.picker.help() end, desc = "Yardım" },
    { "<leader>fk", function() Snacks.picker.keymaps() end, desc = "Kısayollar" },
    { "<leader>fd", function() Snacks.picker.diagnostics() end, desc = "Diagnosticler" },
    { "<leader>fs", function() Snacks.picker.lsp_symbols() end, desc = "Semboller" },
    { "<leader>fc", function() Snacks.picker.files({ cwd = vim.fn.stdpath("config") }) end, desc = "Config dosyaları" },
    { "<leader>ft", function() Snacks.picker.colorschemes() end, desc = "Tema seç" },
    { "<leader>fo", function() require("config.font").family() end, desc = "Font seç (Ghostty)" },
    { "<leader>fz", function() require("config.font").size() end, desc = "Font boyutu (Ghostty)" },
    { "<leader>fn", function() Snacks.notifier.show_history() end, desc = "Bildirim geçmişi" },
    -- Explorer
    { "<leader>e", function() Snacks.explorer() end, desc = "Dosya gezgini" },
    -- Git
    { "<leader>gg", function() Snacks.lazygit() end, desc = "LazyGit" },
    { "<leader>gl", function() Snacks.picker.git_log() end, desc = "Git log" },
    { "<leader>gs", function() Snacks.picker.git_status() end, desc = "Git status" },
    -- LSP gezinti
    { "gd", function() Snacks.picker.lsp_definitions() end, desc = "Tanıma git" },
    { "grr", function() Snacks.picker.lsp_references() end, nowait = true, desc = "Referanslar" },
    { "gri", function() Snacks.picker.lsp_implementations() end, desc = "Implementasyonlar" },
    { "gy", function() Snacks.picker.lsp_type_definitions() end, desc = "Tip tanımı" },
    -- Diğer
    { "<leader>tt", function() Snacks.terminal() end, desc = "Terminal aç/kapa" },
    { "<C-/>", function() Snacks.terminal() end, desc = "Terminal", mode = { "n", "t" } },
    { "<C-_>", function() Snacks.terminal() end, desc = "which_key_ignore", mode = { "n", "t" } }, -- tmux içinde Ctrl-/ böyle gelir
    { "]]", function() Snacks.words.jump(1, true) end, desc = "Sonraki referans" },
    { "[[", function() Snacks.words.jump(-1, true) end, desc = "Önceki referans" },
  },
  init = function()
    -- tmux içinde (extended-keys "always") snacks terminali soramıyor ve Ghostty'yi tanımıyor →
    -- notebook grafikleri "[Image output - install snacks.nvim to view]" diye çıkıyordu.
    -- tmux'a bağlı terminal Ghostty ise snacks'e bunu söylüyoruz (snacks'in kendi SNACKS_<TERM> override'ı).
    if vim.env.TMUX and not vim.env.SNACKS_GHOSTTY then
      local ok, out = pcall(vim.fn.system, { "tmux", "display-message", "-p", "#{client_termname}" })
      if ok and vim.v.shell_error == 0 and out:find("ghostty") then vim.env.SNACKS_GHOSTTY = "1" end
    end

    vim.api.nvim_create_autocmd("User", {
      pattern = "VeryLazy",
      callback = function()
        Snacks.toggle.option("wrap", { name = "Satır kaydırma" }):map("<leader>uw")
        Snacks.toggle.option("relativenumber", { name = "Relative number" }):map("<leader>ur")
        Snacks.toggle.diagnostics():map("<leader>ud")
        Snacks.toggle.inlay_hints():map("<leader>uh")
      end,
    })
  end,
}
