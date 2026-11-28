return {
  "lewis6991/gitsigns.nvim",
  event = { "BufReadPre", "BufNewFile" },
  opts = {
    signs = {
      add = { text = "▎" },
      change = { text = "▎" },
      delete = { text = "" },
      topdelete = { text = "" },
      changedelete = { text = "▎" },
      untracked = { text = "▎" },
    },
    on_attach = function(bufnr)
      local gs = require("gitsigns")
      local function map(mode, l, r, desc)
        vim.keymap.set(mode, l, r, { buffer = bufnr, desc = desc })
      end
      map("n", "]h", function() gs.nav_hunk("next") end, "Sonraki hunk")
      map("n", "[h", function() gs.nav_hunk("prev") end, "Önceki hunk")
      map({ "n", "v" }, "<leader>hs", "<cmd>Gitsigns stage_hunk<CR>", "Hunk stage (tekrar basınca unstage)")
      map({ "n", "v" }, "<leader>hr", "<cmd>Gitsigns reset_hunk<CR>", "Hunk reset")
      map("n", "<leader>hS", gs.stage_buffer, "Buffer stage")
      map("n", "<leader>hR", gs.reset_buffer, "Buffer reset")
      map("n", "<leader>hp", gs.preview_hunk_inline, "Hunk önizle")
      map("n", "<leader>hb", function() gs.blame_line({ full = true }) end, "Satır blame")
      map("n", "<leader>hd", gs.diffthis, "Diff")
      map("n", "<leader>ub", gs.toggle_current_line_blame, "Satır blame aç/kapa")
    end,
  },
}
