-- nvim-treesitter'ın yeni "main" branch'i (eski configs API'si yok).
-- Mac'te gerekli: brew install tree-sitter-cli
local parsers = {
  "bash", "c", "cpp", "css", "dockerfile", "gitignore", "html", "javascript",
  "json", "lua", "markdown", "markdown_inline", "python", "query", "regex",
  "rust", "sql", "toml", "tsx", "typescript", "vim", "vimdoc", "yaml",
}

return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false, -- main branch lazy-load desteklemiyor
    build = ":TSUpdate",
    config = function()
      local ts = require("nvim-treesitter")
      if vim.fn.executable("tree-sitter") == 1 then
        ts.install(parsers)
      else
        vim.notify("tree-sitter CLI yok: brew install tree-sitter-cli", vim.log.levels.WARN)
      end

      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("kemal_treesitter", { clear = true }),
        callback = function(ev)
          -- Parser varsa highlight + indent, yoksa sessizce geç (hata yok)
          if pcall(vim.treesitter.start, ev.buf) then
            vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
          end
        end,
      })
    end,
  },

  {
    "nvim-treesitter/nvim-treesitter-textobjects",
    branch = "main",
    event = "VeryLazy",
    config = function()
      require("nvim-treesitter-textobjects").setup({
        select = { lookahead = true },
        move = { set_jumps = true },
      })
      local select = require("nvim-treesitter-textobjects.select")
      local move = require("nvim-treesitter-textobjects.move")

      -- vaf = fonksiyonu seç, dif = fonksiyon içini sil, cia = parametreyi değiştir...
      local objects = {
        af = "@function.outer", ["if"] = "@function.inner",
        ac = "@class.outer", ic = "@class.inner",
        aa = "@parameter.outer", ia = "@parameter.inner",
      }
      for key, query in pairs(objects) do
        vim.keymap.set({ "x", "o" }, key, function()
          select.select_textobject(query, "textobjects")
        end, { desc = query })
      end

      vim.keymap.set({ "n", "x", "o" }, "]f", function() move.goto_next_start("@function.outer", "textobjects") end, { desc = "Sonraki fonksiyon" })
      vim.keymap.set({ "n", "x", "o" }, "[f", function() move.goto_previous_start("@function.outer", "textobjects") end, { desc = "Önceki fonksiyon" })
    end,
  },
}
