return {
  -- Parantez/tırnak otomatik kapatma
  { "echasnovski/mini.pairs", event = "InsertEnter", opts = {} },

  -- Surround: sa (ekle), sd (sil), sr (değiştir). Örn: saiw" kelimeyi tırnağa alır
  { "echasnovski/mini.surround", event = "VeryLazy", opts = {} },

  -- Harpoon: sık kullandığın 4 dosya arasında tek tuşla geç
  {
    "ThePrimeagen/harpoon",
    branch = "harpoon2",
    dependencies = { "nvim-lua/plenary.nvim" },
    config = function() require("harpoon"):setup() end,
    keys = {
      { "<leader>a", function() require("harpoon"):list():add() end, desc = "Harpoon'a ekle" },
      { "<C-e>", function() local h = require("harpoon"); h.ui:toggle_quick_menu(h:list()) end, desc = "Harpoon menüsü" },
      { "<leader>1", function() require("harpoon"):list():select(1) end, desc = "Harpoon 1" },
      { "<leader>2", function() require("harpoon"):list():select(2) end, desc = "Harpoon 2" },
      { "<leader>3", function() require("harpoon"):list():select(3) end, desc = "Harpoon 3" },
      { "<leader>4", function() require("harpoon"):list():select(4) end, desc = "Harpoon 4" },
    },
  },

  -- TODO/FIXME/NOTE yorumlarını renklendir
  {
    "folke/todo-comments.nvim",
    event = { "BufReadPost", "BufNewFile" },
    dependencies = { "nvim-lua/plenary.nvim" },
    opts = {},
  },
}
