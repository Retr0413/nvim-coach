-- nvim-coach: Neovim のショートカット早見表
--
-- 画面のいちばん下に 3 行の早見表を出し、今の状態（操作中・入力中・選択中…）に合わせて中身を変える。
-- 1 行目は Neovim 標準のキー、2・3 行目はその人の設定から自動で読み取ったキー。
--   :Keys     全部の一覧を開く（リーダーキー + ? でも開く）
--   :KeysBar  下の早見表を出す・消す（次に起動したときも覚えている）
--
-- このファイルを ~/.config/nvim/plugin/ に置くだけで動く。init.lua の変更は要らない。
-- 消すときはこのファイルを削除する。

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
local GROUPS = { "まずこれだけ", "行と単語", "まとめて直す", "移動と選択", "慣れたら" }
local GROUP_SIZE = 5

-- 下の早見表。先頭ほど大事で、幅に入らないものは後ろから省く
local BARS = {
  normal = { "操作中", {
    { "i", "入力する" }, { ":w Enter", "保存" }, { ":q Enter", "閉じる" }, { "u", "元に戻す" },
    { "dd", "行を消す" }, { "yy", "行をコピー" }, { "p", "貼り付け" }, { "ciw", "単語を書き換え" },
    { "/文字 Enter", "検索" }, { "w / b", "単語移動" }, { "gg / G", "先頭 / 末尾" }, { "V", "行を選ぶ" },
  } },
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

local ns = vim.api.nvim_create_namespace("nvim_coach")
local export_file = vim.fn.stdpath("state") .. "/nvim-coach.json"
local off_file = vim.fn.stdpath("state") .. "/nvim-coach-off"
local ROWS = 3
local bar = {} -- win, buf, cmdheight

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

local list_key = ":Keys"

local BAR_MODES = { normal = "n", insert = "i", visual = "x", terminal = "t" }

-- 1 行目に標準のキー、2 行目に本人の設定を、幅に収まる分だけ並べる。文字と色の位置を返す
local function layout(name, width)
  local title, items = BARS[name][1], BARS[name][2]
  local cells = vim.fn.strdisplaywidth
  local lines, marks = { "", "", "" }, {}
  local function push(row, text, hl)
    local from = #lines[row]
    lines[row] = lines[row] .. text
    marks[#marks + 1] = { row - 1, from, #lines[row], hl }
  end
  local function fill(row, list, limit)
    for i, item in ipairs(list) do
      if cells(lines[row]) + cells(item[1] .. item[2]) + 3 > limit then return i end
      push(row, " " .. item[1], "Special")
      push(row, " " .. item[2] .. " ", "Normal")
    end
    return #list + 1
  end

  local mine, mode = {}, BAR_MODES[name]
  if mode then
    local maps = defaults and collect({ mode }, current_buffers()) or {}
    -- 種類（Ctrl 系・リーダーキー・ファイル専用…）を 1 つずつ交互に並べ、偏らないようにする
    local kinds = { {}, {}, {}, {}, {} }
    for _, m in ipairs(maps) do
      if m.want and m.is_clear and cells(m.want) <= 24 then table.insert(kinds[m.rank], { m.key, m.want }) end
    end
    for i = 1, #maps do
      for kind = 1, 3 do mine[#mine + 1] = kinds[kind][i] end
    end
    vim.list_extend(mine, kinds[4])
    vim.list_extend(mine, kinds[5])
    if mode == "n" then
      items = vim.tbl_filter(function(item) return not is_replaced(item[1], maps) end, items)
    end
  end

  local right = "全部見る " .. list_key .. " "
  push(1, "【" .. title .. "】", "Title")
  local next_item = fill(1, items, width - cells(right))
  local gap = width - cells(lines[1]) - cells(right)
  if gap >= 0 then
    lines[1] = lines[1] .. (" "):rep(gap)
    push(1, right, "Comment")
  end
  local rest = mine
  if #mine > 0 then
    push(2, "【自分の設定】", "Title")
  else
    lines[2] = (" "):rep(cells("【" .. title .. "】"))
    rest = vim.list_slice(items, next_item)
  end
  lines[3] = (" "):rep(cells(lines[2]))
  fill(3, vim.list_slice(rest, fill(2, rest, width)), width)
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
  if is_open() or #vim.api.nvim_list_uis() == 0 or vim.o.lines < 18 or vim.o.columns < 40 then return end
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
    lines[#lines + 1] = "     " .. (is_replaced(k[1], maps) and "※ 自分の設定で別の動きに変わっています" or k[4])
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
  if #own == 0 then own = vim.empty_dict() end
  if #replaced == 0 then replaced = vim.empty_dict() end
  pcall(function()
    vim.fn.mkdir(vim.fn.fnamemodify(export_file, ":h"), "p")
    vim.fn.writefile({ vim.json.encode({ maps = own, replaced = replaced }) }, export_file)
  end)
end
vim.api.nvim_create_autocmd("VimLeavePre", { group = group, callback = export })

local function start()
  -- 既に使われているキーは奪わない
  if vim.fn.maparg("<leader>?", "n") == "" then
    vim.keymap.set("n", "<leader>?", open_list, { desc = "nvim-coach" })
    list_key = pretty((vim.g.mapleader or "\\") .. "?")
  end
  if not is_off() then open_bar() end
  if #vim.api.nvim_list_uis() > 0 then
    load_defaults(function()
      draw()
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
