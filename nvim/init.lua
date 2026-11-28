-- Kemal'in Neovim config'i (sıfırdan, Kasım 2026)
-- Gereken: Neovim 0.11+, git, ripgrep, lazygit, tree-sitter-cli, bir Nerd Font

if vim.fn.has("nvim-0.11") == 0 then
  vim.api.nvim_echo({ { "Bu config Neovim 0.11+ istiyor: brew upgrade neovim", "ErrorMsg" } }, true, {})
  return
end

require("config.options")
require("config.keymaps")
require("config.autocmds")
require("config.lazy")
