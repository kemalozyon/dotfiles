-- Notebook hücre görünümü (ipynb.nvim üstüne):
--   ╭─  python ─[3]──────────── ⏎ gir · ⇧⏎ çalıştır · a/b hücre · m md ─╮
--   │  x = 41                                                            │
--   ╰────────────────────────────────────────────────────────────────────╯
--      ┄┄┄┄┄┄┄┄┄┄┄┄
--      çıktı (kodla aynı hizada)
-- - Tam yuvarlak çerçeve, metin kenardan içeride (PAD), ipuçları sadece üst kenarda ve sadece seçili hücrede.
-- - Hücreye girince (edit float) metin aynı sütunda kalır, çerçeve kapanmaz.
-- Eklentinin visuals.render_cell'ini tamamen değiştiriyor, edit.open ve output.render_outputs'u sarmalıyor.
-- Bozulursa ipynb.lua'daki require("config.notebook_ui").setup() satırını silmek yeterli.

local M = {}

local PAD = "  "               -- sol kenar ile metin arası
local OUT_INDENT = 1 + #PAD    -- çıktılar kod metniyle aynı sütundan başlasın
local B = { tl = "╭", tr = "╮", bl = "╰", br = "╯", h = "─", v = "│" }

local devicons_ok, devicons = pcall(require, "nvim-web-devicons")
local type_icons = {
  markdown = devicons_ok and devicons.get_icon_by_filetype("markdown") or nil,
  raw = devicons_ok and "󰦨" or nil,
}
local exec_icons = { busy = devicons_ok and "󰦖" or "*", queued = devicons_ok and "󰔟" or "~" }

local sw = vim.fn.strdisplaywidth

local function facade_win(state)
  local e = state.edit_state
  if e and vim.api.nvim_win_is_valid(e.parent_win) then return e.parent_win end
  local wins = vim.fn.win_findbuf(state.facade_buf)
  local cur = vim.api.nvim_get_current_win()
  for _, w in ipairs(wins) do
    if w == cur then return w end
  end
  return wins[1]
end

local function text_width(win)
  if not win or not vim.api.nvim_win_is_valid(win) then return vim.o.columns end
  local info = vim.fn.getwininfo(win)[1]
  return vim.api.nvim_win_get_width(win) - (info and info.textoff or 0)
end

local function hint_for(cell, editing)
  local cfg = require("ipynb.config").get().border_hints or {}
  if cfg.enabled == false then return nil end
  if editing then
    if cfg.show_on_edit == false then return nil end
    return cell.type == "code" and "esc çık · ⇧⏎ çalıştır · ⌃⏎ kal · ⌥⏎ +hücre" or "esc çık · ⇧⏎ bitir"
  end
  if cfg.show_on_hover == false then return nil end
  if cell.type == "code" then return "⏎ gir · ⇧⏎ çalıştır · a/b hücre · m md" end
  return "⏎ gir · ⇧⏎ göster · a/b hücre · y kod"
end

local function top_border(cell, W, hl, language, hint)
  local icon, label
  if cell.type == "code" then
    label = language or "code"
    icon = require("ipynb.visuals").get_language_icon(label)
  else
    label = cell.type
    icon = type_icons[cell.type]
  end

  local segs, used = {}, 0
  local function add(text, group)
    segs[#segs + 1] = { text, group }
    used = used + sw(text)
  end

  add(B.tl .. B.h .. " " .. (icon and (icon .. " ") or "") .. label .. " ", hl)
  if cell.type == "code" then
    local st = cell.execution_state
    if st and exec_icons[st] then
      add(B.h, hl)
      add("[" .. exec_icons[st] .. "]", st == "busy" and "IpynbExecuting" or "IpynbQueued")
    end
    local n = cell.execution_count
    if n and n ~= vim.NIL then
      add(B.h, hl)
      add(("[%d]"):format(n), "IpynbExecCount")
    end
  end

  local tail = B.h .. B.tr
  local hint_txt = hint and (" " .. hint .. " ") or ""
  local fill = W - used - sw(hint_txt) - sw(tail)
  if fill < 1 then -- ipuçları sığmıyor
    hint_txt = ""
    fill = W - used - sw(tail)
  end
  add(B.h:rep(math.max(fill, 0)), hl)
  if hint_txt ~= "" then add(hint_txt, "IpynbHint") end
  add(tail, hl)
  return segs
end

local facades = {} -- facade buf -> state (genişlik değişince yeniden çizmek için)

-- visuals.render_cell yerine (aynı imza, aynı namespace → eklentinin temizleme akışı aynen çalışır)
local function render_cell(state, cell_idx, is_active, target_buf)
  local ns = vim.api.nvim_create_namespace("notebook_visuals")
  local cells = require("ipynb.cells")
  local cell = state.cells[cell_idx]
  local s, e = cells.get_cell_range(state, cell_idx)
  local cs, ce = cells.get_content_range(state, cell_idx)
  if not cell or not s or not e or not cs or not ce then return end

  local buf = target_buf or state.facade_buf
  local line_count = vim.api.nvim_buf_line_count(buf)
  if e >= line_count or ce >= line_count then return end

  local W = text_width(facade_win(state))
  if buf == state.facade_buf then
    facades[buf] = state
    state.kemal_W = W
  end
  local editing = is_active and state.edit_state and state.edit_state.cell_idx == cell_idx
  local hl = (editing and "IpynbBorderActive") or (is_active and "IpynbBorderHover") or "IpynbBorder"
  local hint = is_active and hint_for(cell, editing) or nil

  local function line_len(l)
    return #(vim.api.nvim_buf_get_lines(buf, l, l + 1, false)[1] or "")
  end

  -- Üst kenar (marker satırını gizle, üstüne çiz)
  vim.api.nvim_buf_set_extmark(buf, ns, s, 0, { end_row = s, end_col = line_len(s), conceal = "", priority = 150 })
  vim.api.nvim_buf_set_extmark(buf, ns, s, 0, {
    virt_text = top_border(cell, W, hl, vim.b[buf].ipynb_language, hint),
    virt_text_pos = "overlay",
    priority = 150,
  })

  -- Alt kenar: düz
  vim.api.nvim_buf_set_extmark(buf, ns, e, 0, { end_row = e, end_col = line_len(e), conceal = "", priority = 150 })
  vim.api.nvim_buf_set_extmark(buf, ns, e, 0, {
    virt_text = { { B.bl .. B.h:rep(math.max(W - 2, 0)) .. B.br, hl } },
    virt_text_pos = "overlay",
    priority = 150,
  })

  -- İçerik: sol kenar + girinti (metni içeri iter), sağ kenar köşelerle aynı sütunda
  for l = cs, ce do
    vim.api.nvim_buf_set_extmark(buf, ns, l, 0, {
      virt_text = { { B.v, hl }, { PAD } },
      virt_text_pos = "inline",
      right_gravity = false,
      priority = 150,
    })
    vim.api.nvim_buf_set_extmark(buf, ns, l, 0, {
      virt_text = { { B.v, hl } },
      virt_text_win_col = W - 1,
      priority = 300,
    })
  end
end

-- Hücre editörü (float) pencereleri: sol kenar statuscolumn ile, sağ kenar decoration provider ile
local cell_wins = {}

local function setup_edit_float()
  local ed = require("ipynb.edit")
  local orig_open = ed.open
  ed.open = function(state, ...)
    local r = orig_open(state, ...)
    local e = state and state.edit_state
    if e and vim.api.nvim_win_is_valid(e.win) then
      vim.wo[e.win].statuscolumn = "%#IpynbBorderActive#" .. B.v .. "%*" .. PAD
      cell_wins[e.win] = true
    end
    return r
  end

  -- [Bug fix] Eklenti hücre editöründeki imlecin SÜTUNUNU da arkadaki notebook'a aktarıyordu: uzun satırda
  -- notebook yana kayıyor, editör penceresi de (buffer konumuna bağlı) sola, satır numaralarının üstüne kayıyordu.
  -- Aynı senkron, sadece satırı takip ederek (sütun 0).
  ed.setup_cursor_sync = function(state)
    local e = state.edit_state
    if not e then return end
    local group = vim.api.nvim_create_augroup("NotebookCursorSync_" .. e.buf, { clear = true })
    vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
      group = group,
      buffer = e.buf,
      callback = function()
        vim.schedule(function()
          local cur = state.edit_state
          if not cur or not vim.api.nvim_win_is_valid(cur.parent_win) or not vim.api.nvim_win_is_valid(cur.win) then
            return
          end
          local line = cur.start_line + vim.api.nvim_win_get_cursor(cur.win)[1]
          pcall(vim.api.nvim_win_set_cursor, cur.parent_win, { line, 0 })
        end)
      end,
    })
  end

  vim.api.nvim_create_autocmd("WinClosed", {
    group = vim.api.nvim_create_augroup("kemal_ipynb_ui", { clear = true }),
    callback = function(ev) cell_wins[tonumber(ev.match)] = nil end,
  })

  local ns = vim.api.nvim_create_namespace("kemal_ipynb_ui")
  local col
  vim.api.nvim_set_decoration_provider(ns, {
    on_win = function(_, win, buf)
      -- Notebook penceresi: metin genişliği çizimdekinden farklıysa (ilk açılışta numara/sign sütunu
      -- henüz hesaplanmamış olur, pencere boyutu değişir...) çerçeveleri yeniden çiz
      local st = facades[buf]
      if st then
        if win == facade_win(st) and not st.kemal_rerender and st.kemal_W ~= text_width(win) then
          st.kemal_rerender = true
          vim.schedule(function()
            st.kemal_rerender = false
            if vim.api.nvim_buf_is_valid(buf) then require("ipynb.visuals").render_all(st) end
          end)
        end
        return false
      end
      if not cell_wins[win] then return false end
      col = vim.api.nvim_win_get_width(win) - (1 + #PAD) - 1 -- float metin alanının son sütunu
      return col > 0
    end,
    on_line = function(_, _, buf, row)
      vim.api.nvim_buf_set_extmark(buf, ns, row, 0, {
        virt_text = { { B.v, "IpynbBorderActive" } },
        virt_text_win_col = col,
        ephemeral = true,
        priority = 300,
      })
    end,
  })
end

-- Çıktıları kodla aynı hizaya kaydır
local function setup_outputs()
  local out = require("ipynb.output")
  local out_ns = vim.api.nvim_create_namespace("notebook_outputs")
  local placeholder = vim.fn.nr2char(0x10EEEE) -- kitty grafik placeholder karakteri
  local orig = out.render_outputs
  out.render_outputs = function(state, cell_idx, ...)
    local r = orig(state, cell_idx, ...)
    local cell = state.cells[cell_idx]
    local id = cell and cell.output_extmark
    if not id then return r end
    local ok, m = pcall(vim.api.nvim_buf_get_extmark_by_id, state.facade_buf, out_ns, id, { details = true })
    if not ok or not m[1] or not (m[3] and m[3].virt_lines) then return r end

    local W = text_width(facade_win(state))
    local lines = {}
    for i, vl in ipairs(m[3].virt_lines) do
      local width, is_img = 0, false
      for _, chunk in ipairs(vl) do
        width = width + sw(chunk[1])
        if chunk[1]:find(placeholder, 1, true) then is_img = true end
      end
      -- grafik geniş ise sağdan kırpılmasın: girintiyi gerektiği kadar azalt
      local ind = is_img and math.max(0, math.min(OUT_INDENT, W - width)) or OUT_INDENT
      local nl = { { (" "):rep(ind) } }
      vim.list_extend(nl, vl)
      lines[i] = nl
    end
    pcall(vim.api.nvim_buf_set_extmark, state.facade_buf, out_ns, m[1], m[2], {
      id = id,
      virt_lines = lines,
      undo_restore = false,
      strict = false,
    })
    return r
  end
end

function M.setup()
  require("ipynb.visuals").render_cell = render_cell
  setup_edit_float()
  setup_outputs()
end

return M
