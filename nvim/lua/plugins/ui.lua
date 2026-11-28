return {
  -- Tema: Ghostty ile aynı Catppuccin Mocha
  {
    "catppuccin/nvim",
    name = "catppuccin",
    lazy = false,
    priority = 1000,
    opts = {
      flavour = "mocha",
      transparent_background = true, -- Ghostty'nin blur'u görünsün
      float = { transparent = true, solid = false },
      integrations = {
        blink_cmp = true,
        gitsigns = true,
        mason = true,
        snacks = { enabled = true },
        treesitter = true,
        which_key = true,
        harpoon = true,
        mini = { enabled = true },
        native_lsp = { enabled = true },
      },
    },
    config = function(_, opts)
      require("catppuccin").setup(opts)

      -- Diğer temalar da şeffaf olsun
      pcall(function()
        require("tokyonight").setup({ transparent = true, styles = { sidebars = "transparent", floats = "transparent" } })
      end)
      pcall(function() require("rose-pine").setup({ styles = { transparency = true } }) end)
      pcall(function() require("kanagawa").setup({ transparent = true }) end)
      pcall(function()
        require("dracula").setup({ transparent_bg = true, italic_comment = true, lualine_bg_color = "NONE" })
      end)

      -- dracula'nın transparent_bg'si sadece ana editör zeminini açıyor (6 grup).
      -- Pickerlar, which-key, hover, Lazy/Mason, tamamlama menüsü ve barlar düz
      -- gri (#282a36) kalıp Ghostty'nin buzlu cam arka planını kapatıyordu.
      -- Catppuccin'deki gibi onların da zeminini açıyoruz; yazı renkleri aynen kalıyor.
      -- (colorscheme'den önce kurulmalı ki açılışta da çalışsın)
      local dracula_clear = {
        "NormalFloat", "FloatBorder", "FloatTitle", "SnacksPickerInput", "SnacksBackdrop",
        "Pmenu", "PmenuExtra", "PmenuKind", "PmenuBorder",
        "BlinkCmpKind", "BlinkCmpLabel", "BlinkCmpLabelDeprecated", "BlinkCmpLabelMatch",
        "StatusLine", "StatusLineNC", "StatusLineTerm", "TabLineFill", "WinBar", "WinBarNC",
        "MsgSeparator", "LspInlayHint", "Terminal",
      }
      vim.api.nvim_create_autocmd("ColorScheme", {
        pattern = "dracula*",
        callback = function()
          for _, name in ipairs(dracula_clear) do
            local hl = vim.api.nvim_get_hl(0, { name = name, link = false })
            hl.bg, hl.ctermbg = nil, nil
            vim.api.nvim_set_hl(0, name, hl)
          end
          -- İmleç satırı dracula'da seçimden bile parlak (#44475a); duvar kağıdının
          -- üstünde kalın gri şerit gibiydi. Dracula'nın kendi zemin rengiyle hafif bir şerit.
          vim.api.nvim_set_hl(0, "CursorLine", { bg = require("dracula").colors().bg })
        end,
      })

      -- Son seçtiğin temayı hatırla (Space ft ile seçince kaydedilir)
      local file = vim.fn.stdpath("data") .. "/kemal_tema.txt"
      local saved = vim.fn.filereadable(file) == 1 and vim.fn.readfile(file)[1] or nil
      if not (saved and pcall(vim.cmd.colorscheme, saved)) then
        vim.cmd.colorscheme("catppuccin-mocha")
      end
      vim.api.nvim_create_autocmd("ColorScheme", {
        callback = function(ev) vim.fn.writefile({ ev.match }, file) end,
      })
    end,
  },

  -- Denemek istersen <leader>ft ile seçilebilen ekstra temalar
  -- (şeffaflık ayarları yukarıda, catppuccin config'inde)
  { "folke/tokyonight.nvim", priority = 1001, config = function() end },
  { "rose-pine/neovim", name = "rose-pine", priority = 1001, config = function() end },
  { "rebelot/kanagawa.nvim", priority = 1001, config = function() end },
  { "Mofiqul/dracula.nvim", priority = 1001, config = function() end },

  -- Statusline
  {
    "nvim-lualine/lualine.nvim",
    event = "VeryLazy",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = {
      options = {
        -- "auto" dracula'da lualine'ın kendi düz gri dracula temasını seçiyor.
        -- Onun yerine dracula.nvim'in temasını (orta kısmı şeffaf) kullan.
        -- Tema değişince lualine bunu yeniden çağırıyor.
        theme = function()
          if (vim.g.colors_name or ""):find("^dracula") then
            package.loaded["lualine.themes.dracula-nvim"] = nil -- dracula-soft'a geçince renkler tazelensin
            return require("lualine.themes.dracula-nvim")
          end
          return "auto"
        end,
        globalstatus = true,
        component_separators = { left = "", right = "" },
        section_separators = { left = "", right = "" },
        disabled_filetypes = { statusline = { "snacks_dashboard" } },
      },
      sections = {
        lualine_a = { "mode" },
        lualine_b = { "branch", "diff", "diagnostics" },
        lualine_c = { { "filename", path = 1 } },
        lualine_x = { "filetype" },
        lualine_y = { "progress" },
        lualine_z = { "location" },
      },
    },
  },

  -- İmleç animasyonu: imleç atlarken arkasında kısa bir iz bırakır (Neovide'daki gibi).
  -- Space uc ile aç/kapa.
  {
    "sphamba/smear-cursor.nvim",
    -- Kapalı: imleç animasyonunu Ghostty shader'ı yapıyor, ikisi üst üste binince imleç bozuk görünüyor
    enabled = false,
    event = "VeryLazy",
    opts = {
      -- İzi "Symbols for Legacy Computing" blok karakterleriyle çiz. Ghostty bunları
      -- fonttan bağımsız kendisi çiziyor (tmux da utf8proc ile genişliklerini doğru
      -- biliyor). İz daha pürüzsüz olur ve şeffaf zeminde altında gölge kalmaz.
      legacy_computing_symbols_support = true,
      -- İmleç insert modda da blok (options.lua'daki guicursor); iz de blok şeklinde olsun.
      vertical_bar_cursor_insert_mode = false,
    },
    config = function(_, opts)
      local smear = require("smear_cursor")
      smear.setup(opts)
      Snacks.toggle({
        name = "İmleç animasyonu",
        get = function() return smear.enabled end,
        set = function(state) smear.enabled = state end,
      }):map("<leader>uc")
    end,
  },

  -- Tuşları unutunca <leader>'a bas, menü açılır
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
      preset = "modern",
      delay = 300,
      spec = {
        { "<leader>c", group = "Kod (LSP)" },
        { "<leader>f", group = "Bul" },
        { "<leader>g", group = "Git" },
        { "<leader>h", group = "Git hunk" },
        { "<leader>k", group = "Notebook (Jupyter)" },
        { "<leader>q", group = "Çıkış" },
        { "<leader>s", group = "Split" },
        { "<leader>t", group = "Tab" },
        { "<leader>u", group = "Aç/Kapa" },
      },
    },
  },
}
