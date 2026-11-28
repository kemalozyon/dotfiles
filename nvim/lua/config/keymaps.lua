local map = vim.keymap.set

-- Temel
map("i", "jk", "<Esc>", { desc = "Insert'ten çık" })
map("n", "<Esc>", "<cmd>nohlsearch<CR>", { desc = "Arama vurgusunu temizle" })
map({ "n", "i", "x" }, "<C-s>", "<cmd>w<CR><Esc>", { desc = "Kaydet" })
map("n", "<leader>qq", "<cmd>qa<CR>", { desc = "Hepsini kapat" })

-- Sarılı satırlarda j/k
map("n", "j", "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })
map("n", "k", "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })

-- Pencereler (tmux içinde de aynı tuşlar)
map("n", "<C-h>", "<C-w>h", { desc = "Sol pencere" })
map("n", "<C-j>", "<C-w>j", { desc = "Alt pencere" })
map("n", "<C-k>", "<C-w>k", { desc = "Üst pencere" })
map("n", "<C-l>", "<C-w>l", { desc = "Sağ pencere" })
map("n", "<C-Up>", "<cmd>resize +2<CR>", { desc = "Yükseklik +" })
map("n", "<C-Down>", "<cmd>resize -2<CR>", { desc = "Yükseklik -" })
map("n", "<C-Left>", "<cmd>vertical resize -2<CR>", { desc = "Genişlik -" })
map("n", "<C-Right>", "<cmd>vertical resize +2<CR>", { desc = "Genişlik +" })

-- Split
map("n", "<leader>sv", "<C-w>v", { desc = "Dikey böl" })
map("n", "<leader>sh", "<C-w>s", { desc = "Yatay böl" })
map("n", "<leader>se", "<C-w>=", { desc = "Eşitle" })
map("n", "<leader>sx", "<cmd>close<CR>", { desc = "Split kapat" })

-- Tab
map("n", "<leader>to", "<cmd>tabnew<CR>", { desc = "Yeni tab" })
map("n", "<leader>tx", "<cmd>tabclose<CR>", { desc = "Tab kapat" })
map("n", "<leader>tn", "<cmd>tabn<CR>", { desc = "Sonraki tab" })
map("n", "<leader>tp", "<cmd>tabp<CR>", { desc = "Önceki tab" })

-- Buffer
map("n", "<S-l>", "<cmd>bnext<CR>", { desc = "Sonraki buffer" })
map("n", "<S-h>", "<cmd>bprevious<CR>", { desc = "Önceki buffer" })

-- Düzenleme
map("v", "J", ":m '>+1<CR>gv=gv", { desc = "Seçimi aşağı taşı" })
map("v", "K", ":m '<-2<CR>gv=gv", { desc = "Seçimi yukarı taşı" })
map("v", "<", "<gv")
map("v", ">", ">gv")
map("x", "p", [["_dP]], { desc = "Panoyu ezmeden yapıştır" })
map({ "n", "v" }, "<leader>x", [["_d]], { desc = "Yank'lemeden sil" })

-- Ortalanmış kaydırma / arama
map("n", "<C-d>", "<C-d>zz")
map("n", "<C-u>", "<C-u>zz")
map("n", "n", "nzzzv")
map("n", "N", "Nzzzv")

-- Diagnostic (0.11 API)
map("n", "]d", function() vim.diagnostic.jump({ count = 1, float = true }) end, { desc = "Sonraki diagnostic" })
map("n", "[d", function() vim.diagnostic.jump({ count = -1, float = true }) end, { desc = "Önceki diagnostic" })
map("n", "<leader>cd", vim.diagnostic.open_float, { desc = "Satır diagnostic" })

-- Terminal modundan çık
map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Terminal modundan çık" })

-- Claude Code / TUI agent'ları tmux pane'inde aç (nvim terminalinde ekran kayıyor)
map("n", "<leader>cc", function()
  if vim.env.TMUX then
    vim.fn.system({ "tmux", "split-window", "-h", "-l", "40%", "-c", vim.fn.getcwd(), "claude" })
  else
    vim.notify("tmux içinde değilsin", vim.log.levels.WARN)
  end
end, { desc = "Claude Code'u yan tmux pane'inde aç" })
