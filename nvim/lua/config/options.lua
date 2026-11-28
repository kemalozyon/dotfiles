vim.g.mapleader = " "
vim.g.maplocalleader = " "
vim.g.have_nerd_font = true

local opt = vim.opt

-- Satır numaraları
opt.number = true
opt.relativenumber = true

-- Girinti
opt.expandtab = true
opt.tabstop = 2
opt.softtabstop = 2
opt.shiftwidth = 2
opt.smartindent = true
opt.breakindent = true

-- Görünüm
opt.wrap = false
opt.linebreak = true          -- wrap açılınca kelimeyi ortadan bölmesin
opt.termguicolors = true
opt.signcolumn = "yes"
opt.cursorline = true
-- İmleç her modda blok (varsayılanda insert'te ince çizgi, replace'te alt çizgiydi).
-- Terminal modu varsayılan haliyle kaldı.
opt.guicursor = "a:block,t:block-blinkon500-blinkoff500-TermCursor"
opt.scrolloff = 8
opt.sidescrolloff = 8
opt.showmode = false            -- mod zaten lualine'da
opt.laststatus = 3              -- tek global statusline
opt.winborder = "rounded"       -- hover/float pencereleri yuvarlak kenarlı
opt.list = true
opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }
opt.fillchars = { eob = " " }

-- Arama
opt.ignorecase = true
opt.smartcase = true
opt.inccommand = "split"        -- :%s yaparken canlı önizleme

-- Splitler
opt.splitright = true
opt.splitbelow = true

-- Dosya / undo
opt.swapfile = false
opt.backup = false
opt.undofile = true
opt.confirm = true              -- kaydedilmemiş dosyada :q yerine sorar

-- Zamanlama
opt.updatetime = 250
opt.timeoutlen = 300

-- Diğer
opt.mouse = "a"
opt.iskeyword:append("-")

-- Sistem panosu (açılışı yavaşlatmasın diye ertelendi)
vim.schedule(function()
  opt.clipboard = "unnamedplus"
end)
