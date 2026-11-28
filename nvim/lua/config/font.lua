-- Space fo: font seç, Space fz: font boyutu (Ghostty).
--
-- Terminaldeki Neovim fontu kendisi seçemez, harfleri Ghostty çizer. Bu yüzden
-- Ghostty config'indeki font-family / font-size satırını değiştirip Ghostty'ye
-- AppleScript ile uyguluyoruz (Ghostty 1.4'teki "perform action" komutu).
-- Tema seçici (Space ft) gibi çalışır: listede gezdikçe canlı önizleme,
-- Enter kaydeder, Esc eski haline döndürür.
local M = {}

-- Ghostty önce ~/.config/ghostty'yi, sonra macOS'taki Application Support'u okur
-- (sonraki öncekini ezer). Var olan en son dosyaya yazıyoruz ki değer kazansın.
local function config_path()
  local dirs = {
    vim.env.HOME .. "/Library/Application Support/com.mitchellh.ghostty/",
    (vim.env.XDG_CONFIG_HOME or (vim.env.HOME .. "/.config")) .. "/ghostty/",
  }
  for _, dir in ipairs(dirs) do
    for _, name in ipairs({ "config.ghostty", "config" }) do
      if vim.uv.fs_stat(dir .. name) then return dir .. name end
    end
  end
end

local function check()
  if vim.fn.has("mac") == 0 then return nil, "Bu özellik macOS'taki Ghostty için" end
  if not (vim.env.TERM_PROGRAM == "ghostty" or vim.env.GHOSTTY_RESOURCES_DIR) then
    return nil, "Ghostty içinde değilsin"
  end
  local path = config_path()
  if not path then return nil, "Ghostty config dosyası bulunamadı" end
  return path
end

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "Font" })
end

-- font-family tekrar edilebilir (ilki ana font, gerisi yedek); ilkini okuyup değiştiriyoruz.
-- font-size tek değer, son yazılan geçerli; hepsini değiştiriyoruz.
local function get(path, key)
  local pat = "^%s*" .. vim.pesc(key) .. "%s*=%s*(.-)%s*$"
  local value
  for _, line in ipairs(vim.fn.readfile(path)) do
    local v = line:match(pat)
    if v then
      value = v:gsub('^"(.*)"$', "%1")
      if key == "font-family" then break end
    end
  end
  return value
end

local function set(path, key, value)
  local backup = path .. ".nvim-yedek"
  if not vim.uv.fs_stat(backup) then vim.uv.fs_copyfile(path, backup) end

  local lines = vim.fn.readfile(path)
  local pat = "^%s*" .. vim.pesc(key) .. "%s*="
  local found = false
  for i, line in ipairs(lines) do
    if line:find(pat) and (key == "font-size" or not found) then
      lines[i] = key .. " = " .. value
      found = true
    end
  end
  if not found then table.insert(lines, key .. " = " .. value) end
  vim.fn.writefile(lines, path)
end

local function osascript(body)
  local script = 'tell application "Ghostty"\n' .. body .. "\nend tell"
  vim.system({ "osascript", "-e", script }, { text = true }, function(r)
    if r.code ~= 0 then
      vim.schedule(function()
        notify("Ghostty'ye ulaşılamadı: " .. vim.trim(r.stderr or ""), vim.log.levels.WARN)
      end)
    end
  end)
end

local FOCUSED = "focused terminal of selected tab of front window"

local function reload()
  osascript(('perform action "reload_config" on %s'):format(FOCUSED))
end

-- set_font_size, Cmd +/- ile elle değiştirilmiş terminallerde de çalışır
-- (config reload o terminallerin boyutuna dokunmuyor).
local function apply_size(size, all)
  local action = ('perform action "set_font_size:%s"'):format(size)
  if all then
    osascript(("repeat with t in terminals\n%s on t\nend repeat"):format(action))
  else
    osascript(("%s on %s"):format(action, FOCUSED))
  end
end

local function ghostty_bin()
  local bin = vim.fn.exepath("ghostty")
  return bin ~= "" and bin or "/Applications/Ghostty.app/Contents/MacOS/ghostty"
end

-- Ghostty'nin bulabildiği (monospace) font aileleri, sırf Ghostty'nin kendi listesi
local function families()
  local ok, r = pcall(function() return vim.system({ ghostty_bin(), "+list-fonts" }, { text = true }):wait() end)
  local ret = {}
  if ok and r.code == 0 then
    for line in r.stdout:gmatch("[^\n]+") do
      if not line:find("^%s") then ret[#ret + 1] = line end
    end
  end
  return ret
end

local g = vim.fn.nr2char
local SAMPLE = table.concat({
  "-- Font önizleme: listede gezdikçe Ghostty'nin fontu değişir",
  "local function selam(isim)",
  "  if isim ~= nil and #isim >= 3 then",
  '    return "Merhaba, " .. isim .. " -> hoş geldin!"',
  "  end",
  "  return nil -- => != == <= >= :: ++ ** /* */",
  "end",
  "",
  "-- 0O  Il1|  {} [] ()  @#$%&  ~^`'\"",
  "-- Türkçe: çÇ ğĞ ıI iİ öÖ şŞ üÜ",
  "-- İkonlar: " .. table.concat({ g(0xe62b), g(0xe620), g(0xe606), g(0xe725), g(0xf07b), g(0xf013) }, "  "),
}, "\n")

---@param o {title:string, items:{text:string, value:string, label?:string}[], current:string, preview:fun(v:string), save:fun(v:string), revert:fun()}
local function pick(o)
  local saved, closed = false, false
  local shown = o.current -- şu an ekranda görünen değer
  local timer = assert(vim.uv.new_timer())

  for _, item in ipairs(o.items) do
    item.preview = { text = SAMPLE, ft = "lua", loc = false }
  end

  Snacks.picker.pick({
    title = o.title,
    items = o.items,
    preview = "preview",
    layout = { preset = "vertical" },
    format = function(item)
      local current = item.value == o.current
      return {
        { current and "● " or "  ", "Special" },
        { item.label or item.text, current and "Special" or nil },
      }
    end,
    on_show = function(picker)
      for i, item in ipairs(picker:items()) do
        if item.value == o.current then
          picker.list:view(i)
          break
        end
      end
    end,
    -- Hızlı gezerken her satırda Ghostty'yi yeniden yüklememek için biraz bekle
    on_change = function(_, item)
      if not item then return end
      timer:stop()
      timer:start(150, 0, vim.schedule_wrap(function()
        if not closed and item.value ~= shown then
          shown = item.value
          o.preview(item.value)
        end
      end))
    end,
    confirm = function(picker, item)
      saved = item ~= nil
      picker:close()
      if item then
        o.save(item.value)
        notify(o.title .. ": " .. (item.label or item.text))
      end
    end,
    on_close = function()
      closed = true
      timer:stop()
      timer:close()
      if not saved and shown ~= o.current then o.revert() end
    end,
  })
end

function M.family()
  local path, err = check()
  if not path then return notify(err, vim.log.levels.WARN) end

  local list = families()
  if #list == 0 then return notify("Ghostty font listesi alınamadı", vim.log.levels.WARN) end

  local current = get(path, "font-family") or ""
  local items = {}
  for _, name in ipairs(list) do
    items[#items + 1] = { text = name, value = name }
  end

  pick({
    title = "Font",
    items = items,
    current = current,
    preview = function(v)
      set(path, "font-family", v)
      reload()
    end,
    save = function(v)
      set(path, "font-family", v)
      reload()
    end,
    revert = function()
      if current ~= "" then set(path, "font-family", current) end
      reload()
    end,
  })
end

function M.size()
  local path, err = check()
  if not path then return notify(err, vim.log.levels.WARN) end

  local current = get(path, "font-size") or "13"
  local values = {}
  for s = 10, 28 do values[#values + 1] = tostring(s) end
  if not vim.tbl_contains(values, current) then
    values[#values + 1] = current
    table.sort(values, function(a, b) return tonumber(a) < tonumber(b) end)
  end

  local items = {}
  for _, v in ipairs(values) do
    items[#items + 1] = { text = v, value = v, label = v .. " pt" }
  end

  pick({
    title = "Font boyutu",
    items = items,
    current = current,
    preview = function(v) apply_size(v, false) end,
    save = function(v)
      set(path, "font-size", v)
      apply_size(v, true) -- açık tüm Ghostty terminallerine
    end,
    revert = function() apply_size(current, false) end,
  })
end

return M
