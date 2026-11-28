-- Notebook'ları tarayıcıdaki Jupyter gibi kullan (ipynb.nvim üstüne katman)
--
-- KOMUT MODU (hücreye girmemişken)          EDİT MODU (hücrenin içi = normal Vim)
--   Enter      hücreye gir (normal mod)       a / i / o ...  insert
--   j / k      sonraki / önceki hücre         Esc            normal moda, tekrar Esc komut moduna
--   a / b      üste / alta yeni hücre         Shift-Enter    çalıştır + sonraki hücre
--   m / y      markdown / kod yap             Ctrl-Enter     çalıştır, hücrede kal
--   x / dd     hücreyi kes                    Alt-Enter      çalıştır + alta yeni hücre
--   c          hücreyi kopyala
--   v / p      alta yapıştır  (V / P üste)
--   Shift-Enter çalıştır + sonraki (son hücredeyse yeni hücre açar)
--   ii / 00    kernel interrupt / restart
--
-- İKİ MODDA DA: Space kA tüm hücreleri çalıştır | Space kR restart + tümünü çalıştır
--               Space kB bu hücre ve altındakileri çalıştır
-- Oklar ve Ctrl-d/u satır satır kaydırır (uzun çıktıları okumak için).
--
-- Eklentinin kendi fonksiyonlarını sarmalıyoruz; eklenti güncellenip bunlar bozulursa
-- ipynb.lua'daki require("config.notebook").setup() satırını silmek yeterli.

local M = {}

local register -- kes/kopyala/yapıştır için tek hücre register'ı

local function cells() return require("ipynb.cells") end
local function facade() return require("ipynb.facade") end
local function kernel() return require("ipynb.kernel") end
local function edit() return require("ipynb.edit") end

local function hint(msg)
  vim.api.nvim_echo({ { msg, "WarningMsg" } }, false, {})
end

local function cell_at_cursor(state)
  local line = vim.api.nvim_win_get_cursor(0)[1] - 1
  return cells().get_cell_at_line(state, line)
end

local function index_of(state, id)
  for i, c in ipairs(state.cells) do
    if c.id == id then return i end
  end
end

-- Seçilen hücre (ve altındaki çıktı) ekrana sığmıyorsa hücreyi pencerenin tepesine al
local function reveal(state, idx)
  local s, e = cells().get_cell_range(state, idx)
  if not s then return end
  local win = vim.api.nvim_get_current_win()
  local top = vim.fn.line("w0") - 1
  if s < top then
    vim.fn.winrestview({ topline = s + 1, topfill = 0 })
    return
  end
  local last = vim.api.nvim_buf_line_count(state.facade_buf) - 1
  local range = e < last and { start_row = top, end_row = e + 1, end_vcol = 0 } or { start_row = top, end_row = e }
  local ok, h = pcall(vim.api.nvim_win_text_height, win, range)
  if ok and h.all > vim.api.nvim_win_get_height(win) then
    vim.fn.winrestview({ topline = s + 1, topfill = 0 })
  end
end

local function select_cell(state, idx)
  idx = math.max(1, math.min(idx, #state.cells))
  local s = cells().get_cell_range(state, idx)
  if not s then return end
  vim.api.nvim_win_set_cursor(0, { s + 2, 0 }) -- +2: 1-indexed + üst çerçeveyi atla
  reveal(state, idx)
end

local function move(state, dir)
  local idx = cell_at_cursor(state) or 1
  select_cell(state, idx + dir * vim.v.count1)
end

local function insert(state, where)
  local idx = cell_at_cursor(state) or #state.cells
  local new = facade().insert_cell(state, where == "above" and idx - 1 or idx, "code")
  select_cell(state, new)
end

local function copy(state, quiet)
  local _, cell = cell_at_cursor(state)
  if not cell then return false end
  register = {
    type = cell.type,
    source = cell.source,
    outputs = vim.deepcopy(cell.outputs or {}),
    execution_count = cell.execution_count,
    metadata = vim.deepcopy(cell.metadata or {}),
  }
  if not quiet then hint("Hücre kopyalandı") end
  return true
end

local function cut(state)
  if #state.cells <= 1 then return hint("Tek hücre silinemez") end
  local idx = cell_at_cursor(state)
  if not idx or not copy(state, true) then return end
  facade().delete_cell(state, idx)
  select_cell(state, math.min(idx, #state.cells))
end

local function paste(state, where)
  if not register then return hint("Register boş (önce x / c / dd)") end
  local idx = cell_at_cursor(state) or #state.cells
  local new = require("ipynb.state").insert_cell(state, where == "above" and idx - 1 or idx, register.type)
  local cell = state.cells[new]
  cell.source = register.source
  cell.outputs = vim.deepcopy(register.outputs)
  cell.execution_count = register.execution_count
  cell.metadata = vim.deepcopy(register.metadata)
  facade().refresh(state)
  select_cell(state, new)
end

local function set_type(state, t)
  local idx = cell_at_cursor(state)
  if idx then facade().set_cell_type(state, idx, t) end
end

local function open_new_below(state, idx)
  local new = facade().insert_cell(state, idx, "code")
  select_cell(state, new)
  vim.schedule(function() edit().open(state) end)
end

-- Çalıştır + sonraki hücre; son hücredeysek alta yeni hücre açıp içine gir (Jupyter gibi)
local function run_and_advance(state, idx)
  local cell = state.cells[idx]
  if not cell then return end
  if cell.type == "code" then kernel().execute(state, idx) end
  if idx < #state.cells then
    select_cell(state, idx + 1)
  else
    open_new_below(state, idx)
  end
end

-- Enter: hücreye gir; j/k ile gelindiyse en son kalınan satır/sütuna dön
local function enter(state)
  local idx, cell = cell_at_cursor(state)
  if not idx then return end
  local cs, ce = cells().get_content_range(state, idx)
  local pos = state.kemal_pos and state.kemal_pos[cell.id]
  local cur = vim.api.nvim_win_get_cursor(0)
  if pos and cs and ce >= cs and ((cur[1] == cs + 1 and cur[2] == 0) or cur[1] < cs + 1 or cur[1] > ce + 1) then
    local row = math.min(pos[1], ce - cs + 1)
    vim.api.nvim_win_set_cursor(0, { cs + row, pos[2] })
  end
  edit().open(state)
end

-- Hücre içindeki (edit float) değişiklikleri hemen hücreye/facade'a yaz.
-- Eklenti bunu TextChangedI'da yapıyor; hızlı yazım/yapıştırma sonrası Shift-Enter'da bu event
-- henüz gelmemiş oluyor → eski kod çalışıyor ve yazılan metin kayboluyordu.
local function flush(state)
  local e = state.edit_state
  if e and vim.api.nvim_buf_is_valid(e.buf) then
    pcall(vim.api.nvim_exec_autocmds, "TextChanged", { group = "NotebookSync_" .. e.buf, buffer = e.buf })
  end
end

local function edit_run(state, how)
  local e = state.edit_state
  if not e then return end
  flush(state)
  if how == "stay" then
    local cell = state.cells[e.cell_idx]
    if cell and cell.type == "code" then kernel().execute(state, e.cell_idx) end
    return
  end
  local id = e.cell_id
  if vim.fn.mode():sub(1, 1) == "i" then vim.cmd("stopinsert") end
  edit().close(state)
  local idx = index_of(state, id)
  if not idx then return end
  if how == "next" then
    run_and_advance(state, idx)
  else -- "insert"
    if state.cells[idx].type == "code" then kernel().execute(state, idx) end
    open_new_below(state, idx)
  end
end

local function restart(state, then_run_all)
  local prompt = then_run_all and "Kernel yeniden başlatılıp tüm hücreler çalıştırılsın mı?"
    or "Kernel yeniden başlatılsın mı?"
  vim.ui.select({ "Evet", "Vazgeç" }, { prompt = prompt }, function(choice)
    if choice ~= "Evet" then return end
    kernel().restart(state, then_run_all) -- restart & run all: eski çıktılar temizlenir (Jupyter gibi)
    -- Bridge komutları sırayla işliyor: restart bitince (kernel hazır) kuyruktaki çalıştırmalar başlar
    if then_run_all then kernel().execute_all_below(state, 1) end
  end)
end

local function run_all(state)
  flush(state)
  kernel().execute_all_below(state, 1)
end

-- Komut modu tuşları (notebook görünümü, buffer-local)
local function apply_command_mode(state)
  local buf = state.facade_buf
  local function map(lhs, fn, desc, nowait)
    vim.keymap.set("n", lhs, fn, { buffer = buf, silent = true, nowait = nowait ~= false, desc = desc })
  end

  map("<CR>", function() enter(state) end, "Hücreye gir")
  map("j", function() move(state, 1) end, "Sonraki hücre")
  map("k", function() move(state, -1) end, "Önceki hücre")
  map("a", function() insert(state, "above") end, "Üste hücre ekle")
  map("b", function() insert(state, "below") end, "Alta hücre ekle")
  map("m", function() set_type(state, "markdown") end, "Markdown yap")
  map("y", function() set_type(state, "code") end, "Kod yap")
  map("x", function() cut(state) end, "Hücreyi kes")
  map("dd", function() cut(state) end, "Hücreyi kes")
  map("c", function() copy(state) end, "Hücreyi kopyala")
  map("v", function() paste(state, "below") end, "Alta yapıştır")
  map("p", function() paste(state, "below") end, "Alta yapıştır")
  map("V", function() paste(state, "above") end, "Üste yapıştır")
  map("P", function() paste(state, "above") end, "Üste yapıştır")
  map("<S-CR>", function()
    local idx = cell_at_cursor(state)
    if idx then run_and_advance(state, idx) end
  end, "Çalıştır + sonraki")
  map("ii", function() kernel().interrupt(state) end, "Kernel interrupt", false)
  map("00", function() restart(state) end, "Kernel restart", false)
  map("<leader>kA", function() run_all(state) end, "Tüm hücreleri çalıştır", false)
  map("<leader>kR", function() restart(state, true) end, "Restart + tümünü çalıştır", false)
  -- Hücreye sadece Enter ile girilir
  for _, k in ipairs({ "i", "I", "A", "o", "O" }) do
    map(k, function() hint("Hücreye girmek için Enter") end, "which_key_ignore", k ~= "i")
  end

  -- Eklentinin facade'da insert'i engelleyen autocmd'inin mesajı artık yanlış; Türkçesiyle değiştir
  for _, au in ipairs(vim.api.nvim_get_autocmds({ event = "InsertEnter", buffer = buf })) do
    if au.desc == "Prevent insert mode in notebook facade" then pcall(vim.api.nvim_del_autocmd, au.id) end
  end
  vim.api.nvim_create_autocmd("InsertEnter", {
    buffer = buf,
    desc = "Notebook görünümünde insert yok",
    callback = function()
      vim.cmd("stopinsert")
      hint("Hücreye girmek için Enter")
    end,
  })

  -- Seçili hücrenin üst çerçevesi pencerenin tepesine gelebilsin (global scrolloff=8 engel oluyordu)
  local function set_so()
    for _, win in ipairs(vim.fn.win_findbuf(buf)) do
      vim.api.nvim_set_option_value("scrolloff", 1, { scope = "local", win = win })
    end
  end
  set_so()
  vim.api.nvim_create_autocmd("BufWinEnter", { buffer = buf, callback = set_so })
end

-- Hücre içi tuşlar (edit float, buffer-local): eklentininkileri senkron düzeltmeli sürümle değiştir
local function apply_edit_mode(state)
  local e = state.edit_state
  if not e then return end
  local o = { buffer = e.buf, silent = true }
  vim.keymap.set({ "n", "i" }, "<S-CR>", function() edit_run(state, "next") end,
    vim.tbl_extend("force", o, { desc = "Çalıştır + sonraki" }))
  vim.keymap.set({ "n", "i" }, "<C-CR>", function() edit_run(state, "stay") end,
    vim.tbl_extend("force", o, { desc = "Çalıştır, kal" }))
  vim.keymap.set({ "n", "i" }, "<M-CR>", function() edit_run(state, "insert") end,
    vim.tbl_extend("force", o, { desc = "Çalıştır + alta yeni hücre" }))
  vim.keymap.set("n", "<leader>kA", function() run_all(state) end,
    vim.tbl_extend("force", o, { desc = "Tüm hücreleri çalıştır" }))
  vim.keymap.set("n", "<leader>kR", function() restart(state, true) end,
    vim.tbl_extend("force", o, { desc = "Restart + tümünü çalıştır" }))
end

function M.setup()
  local km = require("ipynb.keymaps")
  local orig_facade_keys = km.setup_facade_keymaps
  km.setup_facade_keymaps = function(state, ...)
    orig_facade_keys(state, ...)
    apply_command_mode(state)
  end

  local ed = edit()
  local orig_edit_keys = ed.setup_edit_keymaps
  ed.setup_edit_keymaps = function(state, ...)
    orig_edit_keys(state, ...)
    apply_edit_mode(state)
  end

  -- Hücreden her çıkışta (Esc, Ctrl-j/k, hücre ekleme...) önce değişiklikleri yaz, imleç konumunu hatırla
  local orig_close = ed.close
  ed.close = function(state, ...)
    local e = state and state.edit_state
    if e then
      flush(state)
      if vim.api.nvim_win_is_valid(e.win) then
        local pos = vim.api.nvim_win_get_cursor(e.win)
        state.kemal_pos = state.kemal_pos or {}
        state.kemal_pos[e.cell_id] = pos
        if vim.api.nvim_win_is_valid(e.parent_win) then
          -- sütun 0: notebook görünümü yana kaymasın (sütun kemal_pos'ta saklı, Enter oraya döner)
          pcall(vim.api.nvim_win_set_cursor, e.parent_win, { e.start_line + pos[1], 0 })
        end
      end
    end
    return orig_close(state, ...)
  end
end

return M
