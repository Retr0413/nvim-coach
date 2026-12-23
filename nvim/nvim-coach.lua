-- nvim-coach: Neovim のショートカット早見表
--
-- 画面のいちばん下に 3 行の早見表を出し、今の状態（操作中・入力中・選択中…）に合わせて中身を変える。
-- 操作中は、1 行目に移動・検索、2 行目に編集、3 行目にその人の設定から自動で読み取ったキーを、
-- 開発でよく使う順に並べる。
--   :Keys     全部の一覧を開く（リーダーキー + ? でも開く）
--   :KeysBar  下の早見表を出す・消す（次に起動したときも覚えている）
--   :KeysSide ターミナルを横に分割して、一覧を出し続ける・閉じる（リーダーキー + k でも）
--
-- このファイルを ~/.config/nvim/plugin/ に置くだけで動く。init.lua の変更は要らない。
-- 消すときはこのファイルを削除する。

local ns = vim.api.nvim_create_namespace("nvim_coach")

-- 横に出す一覧の色。目的ごとに見出しの色を変え、キーはボタンのように背景を付ける
local SIDE_COLORS = {
  dark = { heads = { "#7dcfff", "#e0af68", "#9ece6a", "#f7768e", "#7aa2f7", "#ff9e64", "#bb9af7" },
    std = { "#c0caf5", "#2f334d" }, own = { "#dcc8ff", "#46347a" }, text = "#d5d9e8", dim = "#6b7394", now = { "#16161e", "#9ece6a" } },
  light = { heads = { "#006a83", "#8a5a00", "#3f6b00", "#b3003b", "#1f4fbf", "#a34a00", "#6b3fc4" },
    std = { "#2e3440", "#d5d9e4" }, own = { "#4b2596", "#e2d6fa" }, text = "#2e3440", dim = "#7a8194", now = { "#ffffff", "#3f6b00" } },
}
local function set_side_colors()
  local c = SIDE_COLORS[vim.o.background] or SIDE_COLORS.dark
  local set = function(name, value) vim.api.nvim_set_hl(0, "NvimCoach" .. name, value) end
  for i, color in ipairs(c.heads) do set("Head" .. i, { fg = color, bold = true, ctermfg = 8 + i % 7 }) end
  set("Std", { fg = c.std[1], bg = c.std[2], bold = true, ctermfg = 15, ctermbg = 8 })
  set("Own", { fg = c.own[1], bg = c.own[2], bold = true, ctermfg = 0, ctermbg = 13 })
  set("Now", { fg = c.now[1], bg = c.now[2], bold = true, ctermfg = 0, ctermbg = 10 })
  set("Text", { fg = c.text })
  set("Dim", { fg = c.dim, ctermfg = 8 })
end

-- 横に出す一覧を描く。data = { mode = 今の状態, now = 今すぐ使うキー, sections = { { 見出し, { { キー, できること, 自分の設定か }, … } }, … } }
local function render_side(buf, data, width, height)
  local cells = vim.fn.strdisplaywidth
  local lines, marks = {}, {}
  local function line() lines[#lines + 1] = "" end
  local function push(text, hl)
    local from = #lines[#lines]
    lines[#lines] = lines[#lines] .. text
    if hl then marks[#marks + 1] = { #lines - 1, from, #lines[#lines], "NvimCoach" .. hl } end
  end

  -- 画面の高さに収まるまで、長い組の後ろ（優先度の低いもの）から省く
  local sections, total, hidden = {}, 4 + (#data.now > 0 and #data.now + 1 or 0), 0
  for i, section in ipairs(data.sections) do
    sections[i] = { section[1], vim.list_slice(section[2]), i }
    total = total + #section[2] + 2
  end
  while total > height do
    local longest, most
    for _, section in ipairs(sections) do
      -- 先頭の 2 組（読む・探す）は開発でいちばん使うので、多めに残す
      local size = #section[2] - (section[3] <= 2 and 4 or 0)
      if #section[2] > 2 and (not longest or size >= most) then longest, most = section, size end
    end
    if not longest then break end
    table.remove(longest[2])
    total, hidden = total - 1, hidden + 1
  end

  local key_width = 6
  local function measure(items)
    for _, item in ipairs(items) do
      local caps = select(2, item[1]:gsub(" / ", ""))
      key_width = math.max(key_width, math.min(18, cells(item[1]) + 2 - caps + caps))
    end
  end
  measure(data.now)
  for _, section in ipairs(sections) do measure(section[2]) end

  local function entry(item, is_dim)
    line()
    push("  ")
    for i, key in ipairs(vim.split(item[1], " / ", { plain = true })) do
      if i > 1 then push(" ") end
      push(" " .. key .. " ", item[3] and "Own" or "Std")
    end
    push((" "):rep(math.max(1, 2 + key_width + 2 - cells(lines[#lines]))))
    local want, room = item[2]:gsub("%c", " "), width - cells(lines[#lines]) - 1
    if cells(want) > room then
      while want ~= "" and cells(want) > room - 1 do want = vim.fn.strcharpart(want, 0, vim.fn.strchars(want) - 1) end
      want = want .. "…"
    end
    push(want, is_dim and "Dim" or "Text")
  end

  line()
  push(" " .. data.mode .. " ", "Now")
  push("  ")
  push(" 自分の設定 ", "Own")
  push(" ")
  push(" 標準 ", "Std")
  if #data.now > 0 then
    line()
    for _, item in ipairs(data.now) do entry(item) end
  end
  for _, section in ipairs(sections) do
    line()
    line()
    push("▌" .. section[1], "Head" .. ((section[3] - 1) % 7 + 1))
    for _, item in ipairs(section[2]) do entry(item, #data.now > 0) end
  end
  line()
  line()
  push(hidden > 0 and (" ほか %d 件は :Keys"):format(hidden) or " 全部見る :Keys", "Dim")
  push("   閉じる ", "Dim")
  push(" " .. (data.close or "q") .. " ", "Std")

  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for _, m in ipairs(marks) do
    vim.api.nvim_buf_set_extmark(buf, ns, m[1], m[2], { end_col = m[3], hl_group = m[4] })
  end
end

-- 分割した側で動く表示専用の Neovim。編集側が書くファイルを見張り、消えたら自分も終わる
if vim.g.nvim_coach_view then
  local file, last, data = vim.g.nvim_coach_view, nil, nil
  for name, value in pairs({
    laststatus = 0, cmdheight = 0, ruler = false, showmode = false, wrap = false, mouse = "a", shadafile = "NONE",
  }) do vim.o[name] = value end
  vim.opt.fillchars = { eob = " " }
  if (vim.env.COLORTERM or ""):find("truecolor") then vim.o.termguicolors = true end
  local function colors()
    vim.api.nvim_set_hl(0, "Normal", {}) -- ターミナルの背景（透過など）をそのまま見せる
    set_side_colors()
  end
  colors()
  local buf = vim.api.nvim_get_current_buf()
  vim.bo[buf].buftype = "nofile"
  for _, key in ipairs({ "q", "<Space>k" }) do
    vim.keymap.set("n", key, "<cmd>qa!<cr>", { buffer = buf, nowait = true })
  end
  vim.api.nvim_create_autocmd("VimLeavePre", { callback = function() vim.fn.delete(file) end })
  local uv = vim.uv or vim.loop
  local function show()
    if data then render_side(buf, data, vim.o.columns, vim.o.lines) end
  end
  vim.api.nvim_create_autocmd("VimResized", { callback = show })
  vim.api.nvim_create_autocmd({ "ColorScheme", "OptionSet" }, { callback = function(ev)
    if ev.event == "ColorScheme" or ev.match == "background" then vim.schedule(colors) end
  end })
  local function poll()
    local ok, text = pcall(vim.fn.readfile, file)
    if not ok then return vim.cmd("qa!") end
    text = table.concat(text, "\n")
    local good, new = pcall(vim.json.decode, text)
    if not good then return end
    if new.pid and uv.kill(new.pid, 0) ~= 0 then return vim.cmd("qa!") end
    if text ~= last then
      last, data = text, new
      show()
      vim.cmd("redraw")
    end
  end
  poll()
  uv.new_timer():start(150, 150, vim.schedule_wrap(poll))
  return
end

if vim.g.loaded_nvim_coach or vim.g.vscode or vim.fn.has("nvim-0.9") == 0 then
  return
end
vim.g.loaded_nvim_coach = true

-- 一覧（Claude Code 側の hooks/keys.ts と同じ内容・同じ順番。ずれは tests/run.sh が見つける）
-- { キー, できること, VSCode の操作, 覚え方 }
local KEYS = {
  { "i", "文字を入力し始める", "そのまま打つ", "insert の i。左下に INSERT と出れば打てる" },
  { "Esc", "入力をやめて操作に戻る", "（なし）", "困ったらまず Esc" },
  { ":w Enter", "保存する", "Cmd+S", "write の w" },
  { ":q Enter", "閉じる", "Cmd+W", "quit の q。保存せず閉じるなら :q!、保存して閉じるなら :wq" },
  { "u", "元に戻す", "Cmd+Z", "undo の u。やり直しは Ctrl+R" },
  { "Ctrl+]", "関数や変数の定義へ飛ぶ", "F12", "戻るのは Ctrl+O。gd に割り当てている人も多い" },
  { "grr", "使われている場所を探す", "Shift+F12", "実装へは gri、名前の変更は grn、修正候補は gra（Neovim 0.11 以降）" },
  { "gO", "ファイル内の関数の一覧を出す", "Cmd+Shift+O", "選んで Enter で飛ぶ（Neovim 0.11 以降）" },
  { "K", "型や説明を見る", "マウスを乗せる", "もう一度 K を押すと中に入れる。q で閉じる" },
  { "]d / [d", "次・前のエラーへ移動する", "F8 / Shift+F8", "] は次、[ は前。Neovim 0.10 以降" },
  { "dd", "行を消す", "Cmd+Shift+K", "消した行は p で貼れるので、切り取りにもなる" },
  { "yy", "行をコピーする", "選択なしで Cmd+C", "yank の y。貼り付けは p" },
  { "p", "貼り付ける", "Cmd+V", "put の p。カーソルの前に貼るなら P" },
  { "o", "下に新しい行を作って書く", "Cmd+Enter", "上に作るなら大文字の O" },
  { "w / b", "次・前の単語へ移動する", "Option+→ / ←", "word の w、back の b" },
  { "ciw", "単語を書き換える", "ダブルクリックして入力", "change + inner + word。「変える・中身・単語」と読む" },
  { "ci\"", "\" の中身を書き換える", "範囲選択して入力", "ciw の w を \" に変えただけ。ci' や ci( も同じ" },
  { "di{", "{ } の中身を全部消す", "範囲選択して Delete", "delete + inner + {。d を c に変えると、消してそのまま書ける" },
  { ".", "直前の変更をもう一度する", "（なし）", "ciw で直した後、別の単語で . を押すと同じ修正になる" },
  { "/文字 Enter", "ファイルの中を検索する", "Cmd+F", "次は n、前は N" },
  { "gg / G", "ファイルの先頭・末尾へ移動する", "Cmd+↑ / ↓", "42G なら 42 行目へ" },
  { "^ / $", "行の先頭・末尾へ移動する", "Cmd+← / →", "行末で書き始めるなら A" },
  { "Ctrl+D / Ctrl+U", "半画面ずつスクロールする", "PageDown / PageUp", "down の D、up の U" },
  { "V", "行をまとめて選ぶ", "Shift+↓", "j / k で広げて、d で消す・y でコピー。文字単位なら小文字の v" },
  { "gcc", "行をコメントにする・戻す", "Cmd+/", "V で選んだ範囲なら gc（Neovim 0.10 以降）" },
  { ":%s/古い/新しい/gc Enter", "ファイル内を確認しながら置換する", "Cmd+Option+F", "1 件ずつ y / n で答える。確認が要らなければ最後の c を外す" },
  { "*", "カーソルの単語をほかの場所で探す", "Cmd+D に近い", "n で次へ。ciw と . を組み合わせると順に直せる" },
  { "%", "対応するかっこへ移動する", "Cmd+Shift+\\", "d% なら、かっこの終わりまで消せる" },
  { ">> / <<", "行を字下げする・戻す", "Cmd+] / [", "V で選んだ範囲なら > を 1 回" },
  { "Ctrl+O", "さっきいた場所へ戻る", "Ctrl+-", "検索や gg で飛んだ後に使う" },
}
local GROUPS = { "まずこれだけ", "コードを読む", "行と単語", "まとめて直す", "移動と選択", "慣れたら" }
local GROUP_SIZE = 5

-- 下の早見表。先頭ほど大事で、幅に入らないものは後ろから省く
local BARS = {
  insert = { "入力中", { { "Esc", "操作に戻る（困ったらまずこれ）" } } },
  visual = { "選択中", {
    { "d", "消す" }, { "y", "コピー" }, { "c", "書き換え" }, { ">", "字下げ" },
    { "gc", "コメント" }, { "j / k", "範囲を広げる" }, { "Esc", "やめる" },
  } },
  operator = { "続けて押す", {
    { "同じキー", "行全体（dd など）" }, { "iw", "単語" }, { 'i"', '" の中' }, { "i(", "( ) の中" },
    { "i{", "{ } の中" }, { "$", "行末まで" }, { "Esc", "やめる" },
  } },
  command = { "コマンド", {
    { "w", "保存" }, { "q", "閉じる" }, { "wq", "保存して閉じる" }, { "q!", "保存せず閉じる" },
    { "Enter", "実行" }, { "Esc", "やめる" },
  } },
  search = { "検索", { { "Enter", "決定" }, { "n / N", "決定後に次 / 前へ" }, { "Esc", "やめる" } } },
  terminal = { "ターミナル", { { "Ctrl+\\ → Ctrl+N", "操作に戻る" } } },
  tree = { "ファイル一覧", {
    { "Enter", "開く" }, { "j / k", "下 / 上" }, { "Ctrl+W → W", "別の画面へ" }, { "?", "使えるキー" }, { ":q Enter", "閉じる" },
  } },
}
-- 操作中の 1・2 行目。{ キー, できること, 条件 }。開発でよく使うものほど前に置く
--   条件 "lsp": 言語機能が動いているファイルだけ / "map": そのキーが割り当てられているときだけ
local MOVE = {
  { "gd", "定義へ飛ぶ", "map", group = 1 }, { "Ctrl+]", "定義へ飛ぶ", "lsp", group = 1 }, { "Ctrl+O", "戻る", group = 1 },
  { "grr", "使われている場所", "lsp", group = 1 }, { "/文字 Enter", "検索", group = 2 }, { "n / N", "次 / 前の結果", group = 2 }, { "*", "同じ単語を検索", group = 2 },
  { "gO", "関数の一覧", "lsp", group = 1 }, { "K", "型・説明", "lsp", group = 1 }, { "]d", "次のエラー", "lsp", group = 1 },
  { "gg / G", "先頭 / 末尾" }, { "w / b", "単語移動" }, { "^ / $", "行頭 / 行末" }, { "Ctrl+D / Ctrl+U", "半画面 下 / 上" },
  { "%", "対のかっこ" },
}
-- 横に出すときの目的別の見出し。group はこの番号（MOVE の既定は 3、EDIT の既定は 4）
local SECTIONS = { "読む・ジャンプ", "探す", "移動する", "書き換える", "保存・閉じる", "Git", "画面・道具" }
local EDIT = {
  { "i", "入力" }, { ":w Enter", "保存", group = 5 }, { ":q Enter", "閉じる", group = 5 }, { "u", "元に戻す" }, { "ciw", "単語を書き換え" },
  { "dd", "行を消す" }, { "yy", "行をコピー" }, { "p", "貼り付け" }, { "gcc", "コメント" }, { ".", "くり返す" },
  { 'ci"', '" の中を書き換え' }, { "V", "行を選ぶ" }, { "o", "下に行を追加" }, { ">>", "字下げ" }, { "Ctrl+R", "やり直す" },
}
local TREES = { ["neo-tree"] = true, NvimTree = true }

-- ここから: 今の Neovim で実際に有効なキーの読み取り ----------------------------------
local MODES = { "n", "i", "x", "t" }
local MODE_TITLES = { n = "操作中", i = "入力中", x = "選択中", t = "ターミナル" }
local IS_MAC = vim.fn.has("mac") == 1

-- 説明（desc）が無い設定のために、よくある割り当て先を言葉に直す
local MEANINGS = {
  [":w"] = "保存する", [":q"] = "閉じる", [":wq"] = "保存して閉じる", [":x"] = "保存して閉じる",
  [":q!"] = "保存せず閉じる", [":qa"] = "全部閉じる", [":nohlsearch"] = "検索の色を消す", [":noh"] = "検索の色を消す",
  [":bnext"] = "次のファイル", [":bn"] = "次のファイル", [":bprevious"] = "前のファイル", [":bp"] = "前のファイル",
  [":bdelete"] = "ファイルを閉じる", [":bd"] = "ファイルを閉じる", [":split"] = "上下に分割", [":vsplit"] = "左右に分割",
  [":sp"] = "上下に分割", [":vs"] = "左右に分割",
  ["<C-W>h"] = "左の画面へ", ["<C-W>j"] = "下の画面へ", ["<C-W>k"] = "上の画面へ", ["<C-W>l"] = "右の画面へ",
  ["<Esc>"] = "操作に戻る", ["i"] = "入力する", [":"] = "コマンドを打つ",
}

local NAMES = {
  Left = "←", Right = "→", Up = "↑", Down = "↓", CR = "Enter", BS = "Backspace", lt = "<", Bslash = "\\",
  Bar = "|", NL = "Ctrl+J",
}
local MODS = { C = "Ctrl", S = "Shift", M = IS_MAC and "Option" or "Alt", A = IS_MAC and "Option" or "Alt", D = IS_MAC and "Cmd" or "Super", T = "Meta" }

-- "<C-S>" → "Ctrl+S"、" ff" → "Space ff" のように読める形へ
local function pretty(lhs)
  local parts, plain = {}, ""
  local function flush()
    if plain ~= "" then parts[#parts + 1] = plain end
    plain = ""
  end
  local rest = lhs:gsub(" ", "<Space>")
  while rest ~= "" do
    local token = rest:match("^<([%w%-]+[^>]*)>")
    if token then
      rest = rest:sub(#token + 3)
      if token == "lt" then
        plain = plain .. "<"
      else
        flush()
        local out = ""
        while token:match("^[CSMADT]%-.") do
          out = out .. MODS[token:sub(1, 1)] .. "+"
          token = token:sub(3)
        end
        parts[#parts + 1] = out .. (NAMES[token] or token)
      end
    else
      local char = vim.fn.strcharpart(rest, 0, 1)
      plain = plain .. char
      rest = rest:sub(#char + 1)
    end
  end
  flush()
  return table.concat(parts, " ")
end

local function meaning(map)
  if map.desc and map.desc ~= "" then return map.desc, true end
  local rhs = map.rhs or ""
  if rhs == "" or rhs:find("<Plug>", 1, true) or rhs:find("<SNR>", 1, true) then return nil end
  local command = rhs:gsub("^<[Cc][Mm][Dd]>", ":"):gsub("^:<C%-[Uu]>", ":"):gsub("<[Cc][Rr]>$", "")
  local known = MEANINGS[command] or MEANINGS[rhs]
  return known or command, known ~= nil
end

local function signature(mode, map)
  return table.concat({ mode, map.lhs, map.rhs or "", map.desc or "" }, "\1")
end

-- 設定なしの Neovim を裏で 1 回だけ動かし、標準の割り当てを調べて差し引く。
-- 標準のキーは版ごとに違うので、決め打ちの表は持たない
local defaults, defaults_job
local function load_defaults(done)
  local code = [[local r={} for _,m in ipairs({"n","i","x","t"}) do for _,k in ipairs(vim.api.nvim_get_keymap(m)) do ]]
    .. [[r[#r+1]={m,k.lhs,k.rhs or "",k.desc or ""} end end io.stdout:write(vim.json.encode(r))]]
  local out = {}
  local ok, job = pcall(vim.fn.jobstart, { vim.v.progpath, "--clean", "--headless", "-n", "-i", "NONE", "-c", "lua " .. code, "-c", "qa!" }, {
    stdout_buffered = true,
    on_stdout = function(_, data) out = data end,
    on_exit = function()
      local good, list = pcall(vim.json.decode, table.concat(out, "\n"))
      defaults = {}
      for _, k in ipairs(good and list or {}) do defaults[table.concat(k, "\1")] = true end
      done()
    end,
  })
  if ok and job > 0 then defaults_job = job else defaults = {} end
end

-- 表示しても役に立たないもの（プラグインの内部用、1 文字の自動補完など）
local function is_noise(mode, map, is_local)
  local lhs, desc = map.lhs, map.desc or ""
  if desc == "nvim-coach" then return true end
  if lhs:find("<Plug>", 1, true) or lhs:find("<SNR>", 1, true) or lhs:find("Mouse", 1, true) then return true end
  if desc:find("which-key", 1, true) or desc:find("autopairs", 1, true) or desc:find("^vim%.lsp%.") or desc:find("^:help") then return true end
  if mode == "i" and (vim.fn.strchars(lhs) == 1 or lhs == "<lt>" or lhs == "<Bar>") then return true end
  return is_local and (lhs == "[[" or lhs == "]]" or lhs == "gO")
end

-- 今の割り当て { mode, lhs, key, want, rhs } を集める。bufs のファイル専用のキー（定義ジャンプなど）も含む
local function collect(modes, bufs)
  local found, seen = {}, {}
  local function add(mode, map, is_local)
    if seen[mode .. map.lhs] then return end
    if not is_local and (defaults or {})[signature(mode, map)] then return end
    if is_noise(mode, map, is_local) then return end
    seen[mode .. map.lhs] = true
    local is_disabled = not map.callback and ((map.rhs or "") == "" or (map.rhs or ""):lower() == "<nop>")
    local want, is_clear
    if not is_disabled then want, is_clear = meaning(map) end
    if mode ~= "n" and want and seen[map.lhs .. "\1" .. want] then want = nil end -- 操作中と同じ動きなら 1 回だけ
    if want then seen[map.lhs .. "\1" .. want] = true end
    found[#found + 1] = { mode = mode, lhs = map.lhs, key = pretty(map.lhs), want = want, is_clear = is_clear, rhs = map.rhs or "", is_local = is_local }
  end
  for _, mode in ipairs(modes) do
    for _, buf in ipairs(bufs) do
      for _, map in ipairs(vim.api.nvim_buf_get_keymap(buf, mode)) do add(mode, map, true) end
    end
    for _, map in ipairs(vim.api.nvim_get_keymap(mode)) do add(mode, map, false) end
  end
  -- 1 回で押せるキー → リーダーキー → ファイル専用 → その他（[ や ] など）の順
  local leader = vim.g.mapleader or "\\"
  local function rank(m)
    if m.want and m.want:match("^[%w_.-]+: ") then return 5 end -- "blink.cmp: ..." のようなプラグイン既定の説明
    if m.lhs:match("^<[^>]+>$") and m.lhs ~= "<Esc>" then return 1 end
    if m.lhs:sub(1, #leader) == leader then return 2 end
    return m.is_local and 3 or 4
  end
  for _, m in ipairs(found) do m.rank = rank(m) end
  table.sort(found, function(a, b)
    if a.rank ~= b.rank then return a.rank < b.rank end
    return a.lhs < b.lhs
  end)
  return found
end

local function file_buffers()
  return vim.tbl_filter(function(b) return vim.api.nvim_buf_is_loaded(b) and vim.bo[b].buftype == "" end, vim.api.nvim_list_bufs())
end

local function current_buffers()
  return vim.bo.buftype == "" and { vim.api.nvim_get_current_buf() } or {}
end

-- 標準キー（"w / b" や "ciw"）が別の動きに変えられているか。
-- 割り当て先にそのキー自身が入っているもの（n → nzz など）は、意味が同じとみなす
local function is_replaced(key, maps)
  if key == "Esc" then return false end
  for part in vim.gsplit(key, " / ", { plain = true }) do
    local lhs = part:gsub("^Ctrl%+(.)$", "<C-%1>")
    if part:match("^[:/].") then lhs = part:sub(1, 1) end
    for _, m in ipairs(maps) do
      if m.mode == "n" and (m.lhs == lhs or (#lhs > 1 and lhs:match("^[cdy]") and m.lhs == lhs:sub(1, 1))) then
        if m.rhs == "" or not m.rhs:find(m.lhs, 1, true) then return true end
      end
    end
  end
  return false
end
-- ここまで: キーの読み取り -------------------------------------------------------------

local this_file = debug.getinfo(1, "S").source:sub(2)
local export_file = vim.fn.stdpath("state") .. "/nvim-coach.json"
local off_file = vim.fn.stdpath("state") .. "/nvim-coach-off"
local ROWS = 3
local bar = {} -- win, buf, cmdheight
local side = nil -- 横に出しているとき: file（別の画面）または win, buf（Neovim 内の分割）

local function mode_name()
  local m = vim.api.nvim_get_mode().mode
  local head = m:sub(1, 1)
  if m:sub(1, 2) == "no" then return "operator" end
  if head == "i" or head == "R" then return "insert" end
  if head == "v" or head == "V" or head == "\22" or head == "s" or head == "S" or head == "\19" then return "visual" end
  if head == "c" then
    local kind = vim.fn.getcmdtype()
    return (kind == "/" or kind == "?") and "search" or "command"
  end
  if head == "t" then return "terminal" end
  return TREES[vim.bo.filetype] and "tree" or "normal"
end

local list_key, side_key = ":Keys", ":KeysSide"

local BAR_MODES = { insert = "i", visual = "x", terminal = "t" }

-- 自分の設定を並べる順。説明の言葉から、開発でよく使う操作ほど前に出す
-- group は横に出すときの見出し（SECTIONS の番号）
local PRIORITY = {
  { "定義", "definition", group = 1 }, { "参照", "reference", group = 1 }, { "文字列検索", "全文", "grep", group = 2 },
  { "カーソルの単語", "word under", group = 2 }, { "ファイル検索", "find file", "files", group = 2 },
  { "次の関数", "前の関数", "next function", group = 1 }, { "名前の変更", "リネーム", "rename", group = 4 },
  { "クイックフィックス", "code action", "修正", group = 4 }, { "エラー", "問題", "diagnostic", group = 1 },
  { "変更箇所", "変更内容", "変更を元に", "hunk", group = 6 }, { "開いている", "buffer", group = 2 },
  { "最近", "recent", "oldfiles", group = 2 }, { "ツリー", "explorer", "tree", group = 7 }, { "git", group = 6 },
  { "ターミナル", "terminal", group = 7 }, { "タブ", "次のファイル", group = 7 }, { "ウィンドウ", "画面", "window", group = 7 },
  { "整形", "format", group = 4 }, { "保存", "save", "write", group = 5 },
}
local function priority(want)
  local text = want:lower()
  for i, words in ipairs(PRIORITY) do
    for _, word in ipairs(words) do
      if text:find(word, 1, true) then return i end
    end
  end
  return #PRIORITY + 1
end

-- 表に書いたキー（"Ctrl+O" や "n / N" の 1 つ目）を、割り当てを調べるための形に直す
local function to_lhs(key)
  local first = key:gsub(" / .*$", "")
  return (first:gsub("^Ctrl%+(.)$", "<C-%1>"))
end

-- 標準キーのうち、今のファイルで使えるものだけを残す。本人が割り当て直したキーは本人の説明に差し替える
local function usable(items, maps, taken, has_lsp)
  local own = {}
  for _, m in ipairs(maps) do own[m.lhs] = m end
  local shown, has_definition = {}, false
  for _, item in ipairs(items) do
    local lhs = to_lhs(item[1])
    local mine, want = own[lhs], item[2]
    local ok = item[3] == nil or (item[3] == "lsp" and has_lsp and (lhs == "<C-]>" or vim.fn.maparg(lhs, "n") ~= ""))
      or (item[3] == "map" and mine ~= nil)
    if item[1] == "Ctrl+]" and has_definition then ok = false end
    if mine and is_replaced(item[1], maps) then
      ok = ok and mine.want ~= nil and mine.is_clear
      want = mine.want
    elseif is_replaced(item[1], maps) then
      ok = false
    end
    if ok then
      if item[1] == "gd" then has_definition = true end
      if mine then taken[lhs] = true end
      shown[#shown + 1] = { item[1], want, mine ~= nil, group = item.group }
    end
  end
  return shown
end

-- 本人の設定を、早見表に出す順（開発でよく使う順）に並べる
local function has_language_server()
  return #vim.lsp.get_clients({ bufnr = 0 }) > 0
end

local function own_items(maps, taken, max_width)
  local picked = {}
  for _, m in ipairs(maps) do
    if m.want and m.is_clear and not taken[m.lhs] and vim.fn.strdisplaywidth(m.want) <= (max_width or 24) then
      picked[#picked + 1] = { m.key, m.want, order = priority(m.want) + (m.rank == 5 and 100 or 0), index = #picked }
    end
  end
  table.sort(picked, function(a, b)
    if a.order ~= b.order then return a.order < b.order end
    return a.index < b.index
  end)
  -- 同じ動きのキーが 2 つあれば 1 つだけ出す（全部は一覧で見られる）
  local seen, result = {}, {}
  for _, item in ipairs(picked) do
    if not seen[item[2]] then result[#result + 1] = { item[1], item[2], true, group = (PRIORITY[item.order] or {}).group } end
    seen[item[2]] = true
  end
  return result
end

-- 3 行の中身を { 見出し, 項目 } で決める。見出しが空の行は、前の行の続き
local function rows_for(name, max_width)
  if name == "normal" then
    local maps, taken = defaults and collect({ "n" }, current_buffers()) or {}, {}
    local move, edit = usable(MOVE, maps, taken, has_language_server()), usable(EDIT, maps, taken)
    return { { "移動・検索", move }, { "編集", edit }, { "自分の設定", own_items(maps, taken, max_width) } }
  end
  local mode = BAR_MODES[name]
  local mine = mode and defaults and own_items(collect({ mode }, current_buffers()), {}, max_width) or {}
  local rows = { { BARS[name][1], BARS[name][2] } }
  rows[#rows + 1] = #mine > 0 and { "自分の設定", mine } or nil
  return rows
end

-- 横に出す内容を目的別にまとめる。項目は { キー, できること, 自分の設定か }
local function by_purpose(maps, has_lsp)
  local taken, groups = {}, {}
  for i = 1, #SECTIONS do groups[i] = {} end
  local function add(items, default)
    for _, item in ipairs(items) do
      local group = groups[item.group or default]
      if group then
        -- 「前の単語へ（Option+←）」のような補足は、キーを横に出しているので省く
        group[#group + 1] = { item[1], (item[2]:gsub("（.-）$", "")), item[3] == true }
      end
    end
  end
  local move, edit = usable(MOVE, maps, taken, has_lsp), usable(EDIT, maps, taken)
  local own = own_items(maps, taken, 40)
  -- 「探す」は全ファイルの検索が本命なので、自分の設定を先に置く
  add(vim.tbl_filter(function(item) return item.group == 2 end, own))
  add(move, 3)
  add(edit, 4)
  add(vim.tbl_filter(function(item) return item.group and item.group ~= 2 end, own))
  local result = {}
  for i, items in ipairs(groups) do
    if #items > 0 then result[#result + 1] = { SECTIONS[i], items } end
  end
  return result
end

-- 幅に収まる分だけを ROWS 行に並べ、文字と色の位置を返す
local function layout(name, width)
  local cells = vim.fn.strdisplaywidth
  local rows = rows_for(name)
  rows = vim.tbl_filter(function(row) return #row[2] > 0 end, rows)
  local lines, marks = {}, {}
  local function push(text, hl)
    local from = #lines[#lines]
    lines[#lines] = lines[#lines] .. text
    marks[#marks + 1] = { #lines - 1, from, #lines[#lines], hl }
  end
  local right = "横に出す " .. side_key .. "  全部見る " .. list_key .. " "
  local indent = 0
  for _, row in ipairs(rows) do indent = math.max(indent, cells("【" .. row[1] .. "】")) end
  for i, row in ipairs(rows) do
    lines[#lines + 1] = ""
    push("【" .. row[1] .. "】", "Title")
    lines[#lines] = lines[#lines] .. (" "):rep(indent - cells(lines[#lines]))
    for _, item in ipairs(row[2]) do
      local need = cells(item[1] .. item[2]) + 3
      local limit = width - (#lines == 1 and cells(right) or 0)
      if cells(lines[#lines]) + need > limit then
        -- 残りの行に余裕があれば折り返す
        if #lines + (#rows - i) >= ROWS or indent + need > width then break end
        lines[#lines + 1] = (" "):rep(indent)
      end
      push(" " .. item[1], "Special")
      push(" " .. item[2] .. " ", "Normal")
    end
  end
  while #lines < ROWS do lines[#lines + 1] = "" end
  local gap = width - cells(lines[1]) - cells(right)
  if gap >= 0 then
    lines[1] = lines[1] .. (" "):rep(gap)
    marks[#marks + 1] = { 0, #lines[1], #lines[1] + #right, "Comment" }
    lines[1] = lines[1] .. right
  end
  return lines, marks
end

local function is_open()
  return bar.win ~= nil and vim.api.nvim_win_is_valid(bar.win)
end

local function draw()
  if not is_open() then return end
  local lines, marks = layout(mode_name(), vim.o.columns)
  vim.bo[bar.buf].modifiable = true
  vim.api.nvim_buf_set_lines(bar.buf, 0, -1, false, lines)
  vim.bo[bar.buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(bar.buf, ns, 0, -1)
  for _, m in ipairs(marks) do
    vim.api.nvim_buf_set_extmark(bar.buf, ns, m[1], m[2], { end_col = m[3], hl_group = m[4] })
  end
end

local function close_bar()
  if is_open() then pcall(vim.api.nvim_win_close, bar.win, true) end
  bar.win = nil
  if bar.cmdheight then
    vim.o.cmdheight = bar.cmdheight
    bar.cmdheight = nil
  end
end

-- コードに重ならないよう、コマンド行を 3 行広げてそこに置く。
-- 普通のウィンドウにしないのは、:q で閉じる対象や Ctrl+W の移動先になるのを避けるため
local function open_bar()
  if side or is_open() or #vim.api.nvim_list_uis() == 0 or vim.o.lines < 18 or vim.o.columns < 40 then return end
  bar.cmdheight = vim.o.cmdheight
  vim.o.cmdheight = math.max(1, bar.cmdheight) + ROWS
  if not (bar.buf and vim.api.nvim_buf_is_valid(bar.buf)) then
    bar.buf = vim.api.nvim_create_buf(false, true)
    vim.bo[bar.buf].bufhidden = "hide"
  end
  bar.win = vim.api.nvim_open_win(bar.buf, false, {
    relative = "editor", row = vim.o.lines - ROWS, col = 0, width = vim.o.columns, height = ROWS,
    style = "minimal", focusable = false, noautocmd = true,
    zindex = 201, -- 200 以下だとコマンド行に置けず、コードの上へ押し上げられる
  })
  vim.wo[bar.win].winhighlight = "NormalFloat:Normal"
  vim.wo[bar.win].wrap = false
  draw()
end

local function is_off() return vim.fn.filereadable(off_file) == 1 end

-- 横に出す内容。今の状態で使うキーを先に、目的別のキーをその下に並べる
local function side_data()
  local name = mode_name()
  local now = {}
  if name ~= "normal" then
    for _, row in ipairs(rows_for(name, 40)) do
      for _, item in ipairs(row[2]) do
        if #now < 10 and not item[2]:match("^[%w_.-]+: ") then now[#now + 1] = { item[1], (item[2]:gsub("（Option.-）$", "")), item[3] == true } end
      end
    end
  end
  local maps = defaults and collect({ "n" }, current_buffers()) or {}
  return { close = side_key, mode = name == "normal" and "操作中" or BARS[name][1], now = now, sections = by_purpose(maps, has_language_server()) }
end

local function side_is_alive()
  if side.file then return vim.fn.filereadable(side.file) == 1 end
  return vim.api.nvim_win_is_valid(side.win)
end

local function close_side()
  if not side then return end
  local old = side
  side = nil
  if old.file then vim.fn.delete(old.file) end -- 表示側はこれを見て終わる
  if old.win and vim.api.nvim_win_is_valid(old.win) then pcall(vim.api.nvim_win_close, old.win, true) end
  if not is_off() then open_bar() end
end

local function write_side()
  local text = vim.json.encode(vim.tbl_extend("error", { pid = vim.fn.getpid() }, side_data()))
  if text == side.text then return end
  side.text = text
  vim.fn.writefile({ text }, side.file .. ".new")
  vim.fn.rename(side.file .. ".new", side.file) -- 書きかけを読ませない
end

local function draw_side_window()
  set_side_colors()
  render_side(side.buf, side_data(), vim.api.nvim_win_get_width(side.win), vim.api.nvim_win_get_height(side.win))
end

local function update_side()
  if not side or side.is_opening then return end
  if not side_is_alive() then return close_side() end
  if side.win then
    if vim.api.nvim_get_current_win() ~= side.win then draw_side_window() end
  else
    write_side()
  end
end

-- 今いるターミナルの分割コマンドで、右に表示専用の Neovim を開く。できたら true
local function split_terminal(file)
  local view = {
    vim.v.progpath, "--clean", "-n", "-i", "NONE", "--cmd", "let g:nvim_coach_view = '" .. file:gsub("'", "''") .. "'", "-S", this_file,
  }
  local function run(command)
    local out = vim.fn.system(command)
    return vim.v.shell_error == 0 and out or nil
  end
  local has = function(name) return vim.fn.executable(name) == 1 end
  if vim.env.HERDR_PANE_ID and has("herdr") then
    local out = run({ "herdr", "pane", "split", vim.env.HERDR_PANE_ID, "--direction", "right", "--ratio", "0.7", "--no-focus" })
    local ok, answer = pcall(vim.json.decode, out or "")
    local id = ok and vim.tbl_get(answer, "result", "pane", "pane_id")
    if not id then return false end
    return run({ "herdr", "pane", "run", id, "exec " .. table.concat(vim.tbl_map(vim.fn.shellescape, view), " ") }) ~= nil
  elseif vim.env.TMUX and has("tmux") then
    return run(vim.list_extend({ "tmux", "split-window", "-h", "-d", "-l", "30%", "-t", vim.env.TMUX_PANE }, view)) ~= nil
  elseif vim.env.WEZTERM_PANE and has("wezterm") then
    if not run(vim.list_extend({ "wezterm", "cli", "split-pane", "--right", "--percent", "30", "--" }, view)) then return false end
    run({ "wezterm", "cli", "activate-pane", "--pane-id", vim.env.WEZTERM_PANE }) -- 編集側に戻る
    return true
  end
  return false
end

local function toggle_side()
  if side and side.is_opening then return end
  if side and side_is_alive() then return close_side() end
  close_bar()
  side = { file = vim.fn.tempname() .. "-keys.json" }
  write_side()
  if split_terminal(side.file) then return end
  -- 分割できるターミナルでなければ、Neovim の中で分割する
  vim.fn.delete(side.file)
  side = { is_opening = true }
  local from = vim.api.nvim_get_current_win()
  vim.cmd("botright vertical 44 new")
  side = { win = vim.api.nvim_get_current_win(), buf = vim.api.nvim_get_current_buf() }
  vim.bo[side.buf].buftype = "nofile"
  vim.bo[side.buf].bufhidden = "wipe"
  vim.bo[side.buf].buflisted = false
  for name, value in pairs({ number = false, relativenumber = false, signcolumn = "no", winfixwidth = true, wrap = false, cursorline = false }) do
    vim.wo[side.win][name] = value
  end
  vim.api.nvim_set_current_win(from)
  draw_side_window()
end

local function toggle_bar()
  if is_open() then
    close_bar()
    vim.fn.mkdir(vim.fn.fnamemodify(off_file, ":h"), "p")
    vim.fn.writefile({}, off_file)
    vim.notify("早見表を消しました。:KeysBar でまた出せます")
  else
    vim.fn.delete(off_file)
    open_bar()
  end
end

local function open_list()
  if not defaults and defaults_job then vim.fn.jobwait({ defaults_job }, 1000) end
  local maps = collect(MODES, current_buffers())
  local lines, marks = {}, {}
  local function pad(text, width) return text .. (" "):rep(width - vim.fn.strdisplaywidth(text)) end
  local function heading(text)
    if #lines > 0 then lines[#lines + 1] = "" end
    lines[#lines + 1] = " ■ " .. text
    marks[#marks + 1] = { #lines - 1, 0, #lines[#lines], "Title" }
  end
  for _, mode in ipairs(MODES) do
    local own = vim.tbl_filter(function(m) return m.mode == mode and m.want end, maps)
    for i, m in ipairs(own) do m.order = (priority(m.want) + (m.rank == 5 and 100 or 0)) * 1000 + i end
    table.sort(own, function(x, y) return x.order < y.order end)
    if #own > 0 then heading("自分の設定（" .. MODE_TITLES[mode] .. "）") end
    for _, m in ipairs(own) do
      local key = "   " .. pad(m.key, 27) .. " "
      lines[#lines + 1] = key .. m.want:gsub("%c", " ")
      marks[#marks + 1] = { #lines - 1, 0, #key, "Special" }
    end
  end
  for i, k in ipairs(KEYS) do
    if (i - 1) % GROUP_SIZE == 0 then
      heading("Neovim標準: " .. GROUPS[(i - 1) / GROUP_SIZE + 1])
    end
    local key, want = "   " .. pad(k[1], 27) .. " ", pad(k[2], 34) .. " "
    lines[#lines + 1] = key .. want .. "VSCode: " .. k[3]
    marks[#marks + 1] = { #lines - 1, 0, #key, "Special" }
    marks[#marks + 1] = { #lines - 1, #key + #want, #lines[#lines], "Comment" }
    lines[#lines + 1] = "     " .. (is_replaced(k[1], maps) and "※ 自分で設定しています（上の「自分の設定」を見てください）" or k[4])
    marks[#marks + 1] = { #lines - 1, 0, #lines[#lines], "Comment" }
  end
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "nvim-coach"
  for _, m in ipairs(marks) do
    vim.api.nvim_buf_set_extmark(buf, ns, m[1], m[2], { end_col = m[3], hl_group = m[4] })
  end
  local width = math.min(100, vim.o.columns - 4)
  local height = math.max(1, math.min(#lines, vim.o.lines - vim.o.cmdheight - 5))
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor", width = width, height = height,
    row = math.max(0, math.floor((vim.o.lines - vim.o.cmdheight - height) / 2) - 1),
    col = math.floor((vim.o.columns - width) / 2),
    style = "minimal", border = "rounded", title = " ショートカット一覧（j / k で移動、q で閉じる） ", title_pos = "center",
  })
  vim.wo[win].wrap = false
  vim.wo[win].cursorline = true
  for _, key in ipairs({ "q", "<Esc>" }) do
    vim.keymap.set("n", key, "<cmd>close<cr>", { buffer = buf, nowait = true, desc = "一覧を閉じる" })
  end
end

vim.api.nvim_create_user_command("Keys", open_list, { desc = "ショートカット一覧" })
vim.api.nvim_create_user_command("KeysBar", toggle_bar, { desc = "下の早見表を出す・消す" })

vim.api.nvim_create_user_command("KeysSide", toggle_side, { desc = "ターミナルを横に分割して一覧を出す・閉じる" })

-- ターミナルや Codex から `nvim -l nvim-coach.lua <命令>` で使う入口 ------------------------
local function cli(command)
  local function say(text) io.stdout:write(text, "\n") end
  local function saved()
    local ok, data = pcall(function() return vim.json.decode(table.concat(vim.fn.readfile(export_file), "\n")) end)
    return ok and type(data.sections) == "table" and data or nil
  end

  if command == "list" then
    local data = saved()
    if data then
      say("# 自分の Neovim で使えるキー（目的別。* は自分の設定）")
      for _, section in ipairs(data.sections) do
        say("\n## " .. section[1])
        for _, item in ipairs(section[2]) do say(("- %s%s : %s"):format(item[1], item[3] and " *" or "", item[2])) end
      end
      say("\n## 自分の設定の全部")
      for _, m in ipairs(data.maps) do say(("- [%s] %s : %s"):format(m.mode, m.key, m.want)) end
    else
      say("# 自分の設定はまだ読み取っていません（早見表を入れて、nvim を一度開いて閉じると読み取ります）")
    end
    say("\n# Neovim 標準のキー（VSCode の操作 / 覚え方）")
    local replaced = {}
    for _, key in ipairs(data and data.replaced or {}) do replaced[key] = true end
    for _, k in ipairs(KEYS) do
      say(("- %s : %s（VSCode: %s / %s）%s"):format(k[1], k[2], k[3], k[4], replaced[k[1]] and " ※自分の設定で変更済み" or ""))
    end
    return 0
  elseif command == "side" then
    local data = saved()
    if not data then
      say("自分の設定をまだ読み取っていません。早見表を入れて、nvim を一度開いて閉じてから、もう一度実行してください。")
      return 1
    end
    local file = vim.fn.stdpath("state") .. "/nvim-coach-view.json"
    if vim.fn.filereadable(file) == 1 then
      vim.fn.delete(file) -- 表示側はこれを見て終わる
      say("横に出していた一覧を閉じました。")
      return 0
    end
    vim.fn.writefile({ vim.json.encode({ mode = "早見表", now = vim.empty_dict(), sections = data.sections }) }, file)
    if split_terminal(file) then
      say("右に一覧を出しました。もう一度実行するか、一覧の中で q を押すと閉じます。")
      return 0
    end
    vim.fn.delete(file)
    say("このターミナルは分割できませんでした（Herdr・tmux・WezTerm の中で使えます）。")
    return 1
  elseif command == "setup" or command == "remove" then
    local target = vim.fn.stdpath("config") .. "/plugin/nvim-coach.lua"
    local uv = vim.uv or vim.loop
    local link = uv.fs_lstat(target)
    if link and link.type == "link" then
      say("リンクで導入済みなので、何も変更していません: " .. target)
      return 0
    end
    if link and (vim.fn.readfile(target, "", 1)[1] or ""):sub(1, 14) ~= "-- nvim-coach:" then
      say("同じ名前の別のファイルがあるため、何も変更していません: " .. target)
      return 1
    end
    if command == "remove" then
      if link then vim.fn.delete(target) end
      say(link and ("早見表を削除しました: " .. target) or "早見表は入っていません。")
      return 0
    end
    vim.fn.mkdir(vim.fn.fnamemodify(target, ":h"), "p")
    if vim.fn.writefile(vim.fn.readfile(this_file, "b"), target, "b") ~= 0 then
      say("書き込めませんでした: " .. target)
      return 1
    end
    say("早見表を入れました。今ある設定は変更していません: " .. target)
    say("nvim を起動すると、画面の下に出ます。横に出すときは :KeysSide です。")
    return 0
  end
  say("使い方: nvim -l nvim-coach.lua list | side | setup | remove")
  return 1
end
if type(arg) == "table" and arg[0] and vim.fn.fnamemodify(arg[0], ":t") == "nvim-coach.lua" then
  os.exit(cli(arg[1]))
end

local group = vim.api.nvim_create_augroup("nvim_coach", { clear = true })

-- Claude Code 側の /nvim-keys でも同じ一覧を出せるよう、読み取った結果を手元のファイルに残す
local function export()
  if not defaults or #vim.api.nvim_list_uis() == 0 then return end
  local maps = collect(MODES, file_buffers())
  local own, replaced = {}, {}
  for _, m in ipairs(maps) do
    if m.want then own[#own + 1] = { mode = MODE_TITLES[m.mode], key = m.key, want = m.want } end
  end
  for _, k in ipairs(KEYS) do
    if is_replaced(k[1], maps) then replaced[#replaced + 1] = k[1] end
  end
  -- 言語機能が動いていない回の終了で、関数ジャンプなどが一覧から消えないようにする
  local has_lsp = #vim.lsp.get_clients() > 0
  local shared = {}
  for _, m in ipairs(maps) do
    if not m.is_local then shared[#shared + 1] = m.mode .. m.lhs .. (m.want or "") end
  end
  local settings = table.concat(shared, "\n")
  local ok, saved = pcall(function() return vim.json.decode(table.concat(vim.fn.readfile(export_file), "\n")) end)
  if ok and saved.has_lsp and not has_lsp and saved.settings == settings then return end
  pcall(function()
    vim.fn.mkdir(vim.fn.fnamemodify(export_file, ":h"), "p")
    vim.fn.writefile({ vim.json.encode({
      maps = own, replaced = replaced, sections = by_purpose(maps, has_lsp), has_lsp = has_lsp, settings = settings,
    }) }, export_file)
  end)
end
vim.api.nvim_create_autocmd("VimLeavePre", { group = group, callback = function()
  export()
  if side and side.file then vim.fn.delete(side.file) end
end })
-- 編集していた最後の画面を :q で閉じたら、一覧も一緒に閉じて Neovim を終われるようにする
vim.api.nvim_create_autocmd("QuitPre", { group = group, callback = function()
  if not (side and side.win) or vim.api.nvim_get_current_win() == side.win then return end
  local others = vim.tbl_filter(function(w)
    return w ~= side.win and vim.api.nvim_win_get_config(w).relative == "" and not TREES[vim.bo[vim.api.nvim_win_get_buf(w)].filetype]
  end, vim.api.nvim_tabpage_list_wins(0))
  if #others <= 1 and vim.api.nvim_win_is_valid(side.win) then
    vim.api.nvim_win_close(side.win, true)
    side = nil
  end
end })

local function start()
  -- 既に使われているキーは奪わない
  if vim.fn.maparg("<leader>?", "n") == "" then
    vim.keymap.set("n", "<leader>?", open_list, { desc = "nvim-coach" })
    list_key = pretty((vim.g.mapleader or "\\") .. "?")
  end
  -- k で始まる割り当て（<leader>kx など）がある人の邪魔もしない
  if vim.fn.mapcheck("<leader>k", "n") == "" then
    vim.keymap.set("n", "<leader>k", toggle_side, { desc = "nvim-coach" })
    side_key = pretty((vim.g.mapleader or "\\") .. "k")
  end
  if not is_off() then open_bar() end
  if #vim.api.nvim_list_uis() > 0 then
    load_defaults(function()
      draw()
      update_side()
      vim.defer_fn(export, 2000) -- 遅れて読み込まれるプラグインを待つ
    end)
  end
end

if vim.v.vim_did_enter == 1 then
  start()
else
  vim.api.nvim_create_autocmd("VimEnter", { group = group, callback = vim.schedule_wrap(start) })
end

vim.api.nvim_create_autocmd({ "ModeChanged", "WinEnter", "BufEnter", "FileType", "CmdlineEnter", "LspAttach" }, {
  group = group,
  callback = function(ev)
    update_side()
    if side and ev.event == "LspAttach" then vim.schedule(update_side) end
    if not is_open() then return end
    draw()
    if ev.event == "LspAttach" then vim.schedule(draw) end -- 本人の LspAttach が後に動く場合
    -- コマンド入力中と「d の続き待ち」では画面が自動で描き直されない
    if ev.event == "CmdlineEnter" or vim.api.nvim_get_mode().mode:sub(1, 2) == "no" then vim.cmd("redraw") end
  end,
})
vim.api.nvim_create_autocmd("VimResized", {
  group = group,
  callback = function()
    if is_off() or vim.v.vim_did_enter == 0 then return end
    close_bar()
    open_bar()
  end,
})
