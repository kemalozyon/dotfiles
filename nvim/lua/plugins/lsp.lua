-- Neovim 0.11+ yerleşik LSP API'si: vim.lsp.config / vim.lsp.enable
-- Hazır varsayılan kısayollar: K (hover), grn (rename), gra (code action),
-- grr (referanslar), gO (semboller), <C-s> insert'te (signature)
return {
  { "mason-org/mason.nvim", cmd = "Mason", opts = { ui = { border = "rounded" } } },

  -- Formatter'ları otomatik kur
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    dependencies = { "mason-org/mason.nvim" },
    event = "VeryLazy",
    opts = { ensure_installed = { "stylua", "ruff", "prettierd", "clang-format" } },
  },

  -- Lua'da vim.* ve plugin API'lerini tanısın diye
  {
    "folke/lazydev.nvim",
    ft = "lua",
    opts = {
      library = {
        { path = "${3rd}/luv/library", words = { "vim%.uv" } },
        { path = "snacks.nvim", words = { "Snacks" } },
      },
    },
  },

  {
    "neovim/nvim-lspconfig", -- sunucu tanımlarını (cmd, root vb.) bu sağlıyor
    event = { "BufReadPre", "BufNewFile" },
    dependencies = {
      "mason-org/mason.nvim",
      "mason-org/mason-lspconfig.nvim",
      "saghen/blink.cmp",
    },
    config = function()
      local sev = vim.diagnostic.severity
      vim.diagnostic.config({
        severity_sort = true,
        underline = true,
        update_in_insert = false,
        float = { border = "rounded", source = "if_many" },
        virtual_text = { spacing = 2, source = "if_many" },
        signs = {
          text = {
            [sev.ERROR] = " ",
            [sev.WARN] = " ",
            [sev.INFO] = " ",
            [sev.HINT] = "󰠠 ",
          },
        },
      })

      -- Tüm sunuculara blink.cmp completion yetenekleri
      vim.lsp.config("*", {
        capabilities = require("blink.cmp").get_lsp_capabilities(),
      })

      vim.lsp.config("lua_ls", {
        settings = {
          Lua = {
            completion = { callSnippet = "Replace" },
            diagnostics = { disable = { "missing-fields" } },
          },
        },
      })

      -- C++ NN projesi için
      -- Mac'te Apple'ın clangd'si sistem header'larını (iostream vb.) sorunsuz bulur;
      -- varsa onu, yoksa Mason'unkini kullan
      local clangd = vim.fn.executable("/usr/bin/clangd") == 1 and "/usr/bin/clangd" or "clangd"
      vim.lsp.config("clangd", {
        cmd = { clangd, "--background-index", "--clang-tidy", "--header-insertion=never" },
        -- Tek dosyalık NeetCode çözümleri için varsayılan C++ standardı
        init_options = { fallbackFlags = { "-std=c++20" } },
      })

      -- Mason sunucuları kurar, mason-lspconfig de vim.lsp.enable ile açar
      require("mason-lspconfig").setup({
        ensure_installed = { "lua_ls", "pyright", "ts_ls", "html", "cssls", "jsonls", "clangd" },
        automatic_enable = true,
      })

      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("kemal_lsp", { clear = true }),
        callback = function(ev)
          local function map(keys, fn, desc, mode)
            vim.keymap.set(mode or "n", keys, fn, { buffer = ev.buf, desc = "LSP: " .. desc })
          end
          map("gD", vim.lsp.buf.declaration, "Deklarasyon")
          map("<leader>ca", vim.lsp.buf.code_action, "Code action", { "n", "v" })
          map("<leader>cr", vim.lsp.buf.rename, "Yeniden adlandır")
          map("<leader>cR", function()
            if not pcall(vim.cmd, "lsp restart") then vim.cmd("LspRestart") end
          end, "LSP yeniden başlat")
        end,
      })
    end,
  },
}
