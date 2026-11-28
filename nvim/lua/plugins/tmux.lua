-- nvim split'leri ve tmux pane'leri arasında aynı tuşlarla gezinme.
-- Ctrl-h/j/k/l: önce nvim içinde gezinir, kenara gelince tmux pane'ine geçer.
-- tmux tarafı: ~/dotfiles/tmux/tmux.conf ("vim-tmux-navigator" bölümü). tmux dışında normal pencere gezintisi gibi çalışır.
return {
  "christoomey/vim-tmux-navigator",
  cmd = { "TmuxNavigateLeft", "TmuxNavigateDown", "TmuxNavigateUp", "TmuxNavigateRight", "TmuxNavigatePrevious" },
  keys = {
    { "<C-h>", "<cmd>TmuxNavigateLeft<CR>", desc = "Sol pencere / pane" },
    { "<C-j>", "<cmd>TmuxNavigateDown<CR>", desc = "Alt pencere / pane" },
    { "<C-k>", "<cmd>TmuxNavigateUp<CR>", desc = "Üst pencere / pane" },
    { "<C-l>", "<cmd>TmuxNavigateRight<CR>", desc = "Sağ pencere / pane" },
  },
  init = function()
    vim.g.tmux_navigator_no_wrap = 1 -- en kenardayken karşı tarafa sarmasın
  end,
}
