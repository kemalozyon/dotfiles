-- Jupyter notebook'lar: ipynb.nvim (https://github.com/ajbucci/ipynb.nvim)
-- .ipynb dosyasını gerçek hücrelerle açar; çıktılar ve grafikler hücre altında görünür.
--
-- Tarayıcıdaki Jupyter gibi iki mod var (ayrıntı: lua/config/notebook.lua):
--   Komut modu: j/k hücre gez, a/b üste/alta hücre, m/y markdown/kod, x/c/v kes/kopyala/yapıştır,
--               dd kes, ii interrupt, 00 restart. Hücreye SADECE Enter ile girilir.
--   Edit modu : hücrenin içi normal Vim (a/i/o ile insert). Esc → normal mod, tekrar Esc → komut modu.
--
-- İki modda da:
--   Shift-Enter  çalıştır + sonraki   | Ctrl-Enter çalıştır, kal | Alt-Enter çalıştır + alta yeni hücre
--   Space kA     tüm hücreleri çalıştır | Space kR restart + tümünü çalıştır
--   Space kB     bu hücre ve altındakiler | Space kC tüm çıktıları temizle
--   Space ko     çıktıyı büyük pencerede aç (kopyalamak için)
--   Space k0     kernel restart | Space ki interrupt | Space kj hücre listesi
--   Space kk     kernel seç (Jupyter kernel'leri + .venv / ~/.venvs ortamları)
-- Not: eski molten kurulumu ~/.config/nvim/_eski_notebook içinde duruyor.

return {
  {
    "ajbucci/ipynb.nvim",
    dependencies = {
      "nvim-treesitter/nvim-treesitter",
      "neovim/nvim-lspconfig",
      "nvim-tree/nvim-web-devicons",
      "folke/snacks.nvim", -- grafikler için (snacks image)
    },
    opts = {
      keymaps = {
        execute_all_below = "<leader>kB",
      },
      highlights = {
        output = "Normal", -- çıktılar silik görünmesin
      },
      kernel = {
        auto_connect = true, -- eklenti bu sürümde okumuyor; aşağıda open_notebook sarmalayıcısıyla uygulanıyor
      },
    },
    config = function(_, opts)
      require("ipynb").setup(opts)
      local kernel = require("ipynb.kernel")
      local nb_state = require("ipynb.state")

      -- [Geçici düzeltme 1] Kernel, Jupyter'deki gibi notebook'un klasöründe çalışsın (../data/... yolları).
      -- Eklenti bridge'i nvim'in cwd'sinde başlatıyor. Sadece start_bridge çağrısı süresince jobstart'a
      -- o notebook'un klasörünü cwd olarak veriyoruz (kernel bridge'in cwd'sini miras alır).
      local orig_start_bridge = kernel.start_bridge
      kernel.start_bridge = function(state, python_path)
        local dir = state and state.source_path and vim.fn.fnamemodify(state.source_path, ":p:h")
        if not dir or vim.fn.isdirectory(dir) == 0 then return orig_start_bridge(state, python_path) end
        local jobstart = vim.fn.jobstart
        vim.fn.jobstart = function(cmd, jopts)
          jopts = jopts or {}
          if jopts.cwd == nil then jopts.cwd = dir end
          return jobstart(cmd, jopts)
        end
        local ok, res = pcall(orig_start_bridge, state, python_path)
        vim.fn.jobstart = jobstart
        if not ok then error(res, 0) end
        return res
      end

      -- [Geçici düzeltme 2] kernel.auto_connect: notebook tamamen açıldıktan sonra kernel'i başlat.
      -- (FileType + defer_fn çalışmıyordu: açılışta images.lua'daki vim.wait() timer'ı, buffer
      -- komutları tanımlanmadan önce tetikliyordu.)
      local nb_io = require("ipynb.io")
      local orig_open = nb_io.open_notebook
      nb_io.open_notebook = function(buf, path)
        orig_open(buf, path)
        if not require("ipynb.config").get().kernel.auto_connect then return end
        vim.schedule(function()
          local st = nb_state.get(buf)
          if st and not kernel.is_connected(st) and not (st.kernel and st.kernel.job_id) then
            kernel.connect(st)
          end
        end)
      end

      -- [Geçici düzeltme 5] Hiç çalıştırılmamış / çıktısı temizlenmiş kod hücresinde execution_count nil
      -- kalıyor ve JSON'a hiç yazılmıyor → nbformat "execution_count is a required property" hatası.
      -- Kaydederken nil'i null (vim.NIL) yap; state'e dokunmamak için hücrelerin kopyasıyla yaz.
      local orig_write = nb_io.write_ipynb
      nb_io.write_ipynb = function(path, cells, metadata)
        local out = {}
        for i, c in ipairs(cells) do
          out[i] = (c.type == "code" and c.execution_count == nil)
            and vim.tbl_extend("force", {}, c, { execution_count = vim.NIL }) or c
        end
        return orig_write(path, out, metadata)
      end

      -- [Geçici düzeltme 3] Tema değişince (Space ft) çıktı/çerçeve renk link'leri kaybolmasın
      vim.api.nvim_create_autocmd("ColorScheme", {
        group = vim.api.nvim_create_augroup("kemal_ipynb_hl", { clear = true }),
        callback = function() require("ipynb.visuals").setup_highlights() end,
      })

      -- Space kk: VS Code'daki "Select Kernel" gibi.
      --   [Jupyter] kayıtlı kernel'ler (jupyter kernelspec list) → notebook'a yazılır, kernel yeniden başlar
      --   [Ortam]   bulunan Python ortamları (.venv, ~/.venvs/*) → o ortamın python3 kernel'i
      local function python_envs()
        local list, seen = {}, {}
        local function add(label, py)
          py = vim.fn.expand(py) -- resolve etme: venv symlink'i çözülürse venv kaybolur
          if vim.fn.executable(py) == 1 and not seen[py] then
            seen[py] = true
            list[#list + 1] = { kind = "env", label = label, path = py }
          end
        end
        local dir = vim.fn.expand("%:p:h")
        while dir and dir ~= "" do
          for _, v in ipairs({ ".venv", "venv", "env" }) do
            add(vim.fn.fnamemodify(dir, ":t") .. "/" .. v, dir .. "/" .. v .. "/bin/python")
          end
          local parent = vim.fn.fnamemodify(dir, ":h")
          if parent == dir then break end
          dir = parent
        end
        if vim.env.VIRTUAL_ENV then add("aktif venv", vim.env.VIRTUAL_ENV .. "/bin/python") end
        for _, py in ipairs(vim.fn.glob("~/.venvs/*/bin/python", false, true)) do
          add("~/.venvs/" .. vim.fn.fnamemodify(py, ":h:h:t"), py)
        end
        return list
      end

      -- [Geçici düzeltme 4] set_kernel_name dili kernel ADINDAN tahmin ediyor ("cmapss-failure" → dil
      -- "cmapss-failure", syntax/LSP bozulur). Kernelspec'in kendi language alanıyla düzeltiyoruz
      -- (eklentideki local set_language'in aynısı).
      local function fix_language(state, lang, display_name)
        local md = state.metadata
        md.kernelspec.language = lang
        if display_name then md.kernelspec.display_name = display_name end
        md.language_info = md.language_info or {}
        md.language_info.name = lang
        local buf = state.facade_buf
        if buf and vim.api.nvim_buf_is_valid(buf) then
          vim.b[buf].ipynb_language = lang
          vim.treesitter.stop(buf)
          vim.treesitter.start(buf, "ipynb")
        end
        local sb = state.shadow_buf
        if sb and vim.api.nvim_buf_is_valid(sb) and state.shadow_lang ~= lang then
          vim.bo[sb].filetype = lang
          state.shadow_lang = lang
          vim.api.nvim_buf_call(sb, function()
            vim.api.nvim_exec_autocmds("FileType", { buffer = sb, modeline = false })
          end)
        end
        require("ipynb.visuals").render_all(state)
      end

      -- Kernel'i durdurup (isteğe bağlı başka python ile) yeniden başlat
      local function restart(state, path)
        kernel.shutdown(state)
        vim.defer_fn(function() kernel.connect(state, { python_path = path }) end, 500)
      end

      vim.keymap.set("n", "<leader>kk", function()
        local buf = vim.api.nvim_get_current_buf()
        local state = nb_state.get(buf)
        if not state then return vim.notify("Bu bir notebook değil", vim.log.levels.WARN) end
        kernel.list_kernels(state.source_path, function(kernels, err)
          if err then vim.notify(err, vim.log.levels.WARN) end
          local items = {}
          for _, k in ipairs(kernels or {}) do
            items[#items + 1] = { kind = "spec", label = k.display_name, name = k.name, language = k.language }
          end
          table.sort(items, function(x, y) return x.label < y.label end)
          vim.list_extend(items, python_envs())
          if #items == 0 then return vim.notify("Kernel bulunamadı", vim.log.levels.WARN) end
          vim.ui.select(items, {
            prompt = "Kernel seç",
            format_item = function(it)
              if it.kind == "spec" then return "[Jupyter] " .. it.label .. "  (" .. it.name .. ")" end
              return "[Ortam]   " .. it.label .. "  →  " .. it.path
            end,
          }, function(choice)
            if not choice then return end
            vim.schedule(function()
              if choice.kind == "spec" then
                -- Liste zaten jupyter'den geldi; NotebookSetKernel'in asenkron doğrulamasını beklemeden yaz
                kernel.set_kernel_name(state, choice.name)
                fix_language(state, choice.language or "python", choice.label)
                return restart(state, nil)
              end
              -- Ortam: içinde ipykernel + jupyter_client var mı?
              vim.system({ choice.path, "-c", "import ipykernel, jupyter_client" }, { text = true }, function(r)
                vim.schedule(function()
                  if r.code ~= 0 then
                    return vim.notify(choice.path .. " içinde ipykernel/jupyter_client yok.\n"
                      .. "Proje klasöründe: uv add --dev ipykernel", vim.log.levels.ERROR)
                  end
                  kernel.set_kernel_name(state, "python3") -- o ortamın kendi python3 kernel'i
                  restart(state, choice.path)
                end)
              end)
            end)
          end)
        end)
      end, { desc = "Kernel seç (VS Code gibi)" })

      -- Jupyter tarzı komut modu / edit modu tuşları + hücre içi senkron düzeltmesi
      require("config.notebook").setup()
      -- Hücre görünümü: tam yuvarlak çerçeve, içeriden yazı, ipuçları sadece üstte
      require("config.notebook_ui").setup()
    end,
  },

  -- Markdown hücrelerini güzel göster (başlıklar, listeler, tablolar)
  {
    "MeanderingProgrammer/render-markdown.nvim",
    ft = { "markdown", "ipynb" },
    dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-tree/nvim-web-devicons" },
    opts = {
      file_types = { "markdown", "ipynb" },
      overrides = { filetype = { ipynb = { anti_conceal = { enabled = false } } } },
    },
  },
}
