// Neovim 標準のキーだけを載せる（プラグインや個人の設定が要るものは載せない）。
// 並び順がそのまま覚える順番。最初の 5 つだけで「開いて・直して・閉じる」ができる。
export type Key = {
  id: string
  key: string
  want: string
  vscode: string
  tip: string
  words: string
}

export const KEYS: readonly Key[] = [
  { id: 'insert', key: 'i', want: '文字を入力し始める', vscode: 'そのまま打つ', tip: 'insert の i。左下に INSERT と出れば打てる', words: '入力 書く 打てない 文字が打てない 挿入 編集' },
  { id: 'esc', key: 'Esc', want: '入力をやめて操作に戻る', vscode: '（なし）', tip: '困ったらまず Esc', words: '戻る 困った 抜ける 入力を終える ノーマルモード 効かない' },
  { id: 'save', key: ':w Enter', want: '保存する', vscode: 'Cmd+S', tip: 'write の w', words: '保存 セーブ 書き込み' },
  { id: 'quit', key: ':q Enter', want: '閉じる', vscode: 'Cmd+W', tip: 'quit の q。保存せず閉じるなら :q!、保存して閉じるなら :wq', words: '終了 終わる 閉じる 出られない 抜けられない 保存せず 破棄' },
  { id: 'undo', key: 'u', want: '元に戻す', vscode: 'Cmd+Z', tip: 'undo の u。やり直しは Ctrl+R', words: '取り消す 戻す アンドゥ やり直し redo 間違えた' },

  { id: 'def', key: 'Ctrl+]', want: '関数や変数の定義へ飛ぶ', vscode: 'F12', tip: '戻るのは Ctrl+O。gd に割り当てている人も多い', words: '関数ジャンプ 定義 ジャンプ 飛ぶ 宣言' },
  { id: 'refs', key: 'grr', want: '使われている場所を探す', vscode: 'Shift+F12', tip: '実装へは gri、名前の変更は grn、修正候補は gra（Neovim 0.11 以降）', words: '参照 呼び出し元 使用箇所 リネーム 名前変更 実装' },
  { id: 'outline', key: 'gO', want: 'ファイル内の関数の一覧を出す', vscode: 'Cmd+Shift+O', tip: '選んで Enter で飛ぶ（Neovim 0.11 以降）', words: '関数一覧 アウトライン シンボル 見出し' },
  { id: 'hover', key: 'K', want: '型や説明を見る', vscode: 'マウスを乗せる', tip: 'もう一度 K を押すと中に入れる。q で閉じる', words: '型 ドキュメント 説明 ホバー' },
  { id: 'diag', key: ']d / [d', want: '次・前のエラーへ移動する', vscode: 'F8 / Shift+F8', tip: '] は次、[ は前。Neovim 0.10 以降', words: 'エラー 警告 診断 問題' },

  { id: 'dd', key: 'dd', want: '行を消す', vscode: 'Cmd+Shift+K', tip: '消した行は p で貼れるので、切り取りにもなる', words: '行削除 切り取り カット 一行 delete' },
  { id: 'yy', key: 'yy', want: '行をコピーする', vscode: '選択なしで Cmd+C', tip: 'yank の y。貼り付けは p', words: '行コピー 複製 yank' },
  { id: 'paste', key: 'p', want: '貼り付ける', vscode: 'Cmd+V', tip: 'put の p。カーソルの前に貼るなら P', words: '貼り付け ペースト paste' },
  { id: 'open', key: 'o', want: '下に新しい行を作って書く', vscode: 'Cmd+Enter', tip: '上に作るなら大文字の O', words: '改行 行を追加 新しい行 上に行' },
  { id: 'word', key: 'w / b', want: '次・前の単語へ移動する', vscode: 'Option+→ / ←', tip: 'word の w、back の b', words: '単語移動 進む 次の単語 前の単語 カーソル' },

  { id: 'ciw', key: 'ciw', want: '単語を書き換える', vscode: 'ダブルクリックして入力', tip: 'change + inner + word。「変える・中身・単語」と読む', words: '単語変更 置き換え 変数名 リネーム' },
  { id: 'ciq', key: 'ci"', want: '" の中身を書き換える', vscode: '範囲選択して入力', tip: "ciw の w を \" に変えただけ。ci' や ci( も同じ", words: '文字列 クォート 引用符 かっこ カッコ 括弧 引数' },
  { id: 'dib', key: 'di{', want: '{ } の中身を全部消す', vscode: '範囲選択して Delete', tip: 'delete + inner + {。d を c に変えると、消してそのまま書ける', words: '関数の中身 ブロック 波かっこ 括弧 削除 全部' },
  { id: 'dot', key: '.', want: '直前の変更をもう一度する', vscode: '（なし）', tip: 'ciw で直した後、別の単語で . を押すと同じ修正になる', words: '繰り返す 同じ操作 リピート 繰り返し' },
  { id: 'search', key: '/文字 Enter', want: 'ファイルの中を検索する', vscode: 'Cmd+F', tip: '次は n、前は N', words: '検索 探す 見つける find 次の結果' },

  { id: 'ggG', key: 'gg / G', want: 'ファイルの先頭・末尾へ移動する', vscode: 'Cmd+↑ / ↓', tip: '42G なら 42 行目へ', words: '先頭 最後 一番上 一番下 末尾 行番号 指定した行' },
  { id: 'line', key: '^ / $', want: '行の先頭・末尾へ移動する', vscode: 'Cmd+← / →', tip: '行末で書き始めるなら A', words: '行頭 行末 行の最後 行の最初' },
  { id: 'half', key: 'Ctrl+D / Ctrl+U', want: '半画面ずつスクロールする', vscode: 'PageDown / PageUp', tip: 'down の D、up の U', words: 'スクロール 下へ 上へ ページ 画面' },
  { id: 'visual', key: 'V', want: '行をまとめて選ぶ', vscode: 'Shift+↓', tip: 'j / k で広げて、d で消す・y でコピー。文字単位なら小文字の v', words: '選択 範囲 複数行 まとめて' },
  { id: 'comment', key: 'gcc', want: '行をコメントにする・戻す', vscode: 'Cmd+/', tip: 'V で選んだ範囲なら gc（Neovim 0.10 以降）', words: 'コメントアウト コメント 解除' },

  { id: 'replace', key: ':%s/古い/新しい/gc Enter', want: 'ファイル内を確認しながら置換する', vscode: 'Cmd+Option+F', tip: '1 件ずつ y / n で答える。確認が要らなければ最後の c を外す', words: '置換 一括 全部変える 置き換え replace' },
  { id: 'star', key: '*', want: 'カーソルの単語をほかの場所で探す', vscode: 'Cmd+D に近い', tip: 'n で次へ。ciw と . を組み合わせると順に直せる', words: '同じ単語 検索 使われている 変数' },
  { id: 'percent', key: '%', want: '対応するかっこへ移動する', vscode: 'Cmd+Shift+\\', tip: 'd% なら、かっこの終わりまで消せる', words: '括弧 カッコ 対応 閉じかっこ' },
  { id: 'indent', key: '>> / <<', want: '行を字下げする・戻す', vscode: 'Cmd+] / [', tip: 'V で選んだ範囲なら > を 1 回', words: 'インデント 字下げ タブ' },
  { id: 'jump', key: 'Ctrl+O', want: 'さっきいた場所へ戻る', vscode: 'Ctrl+-', tip: '検索や gg で飛んだ後に使う', words: '前の場所 戻る ジャンプ 元の位置' },
]

// KEYS を先頭から 5 つずつ区切った見出し
export const GROUPS = ['まずこれだけ', 'コードを読む', '行と単語', 'まとめて直す', '移動と選択', '慣れたら'] as const
export const GROUP_SIZE = 5

const clean = (text: string) =>
  text.normalize('NFKC').toLowerCase().replace(/[\s、。・？?!！「」]/g, '')

const pairs = (text: string) => {
  const chars = [...clean(text)]
  return new Set(chars.slice(1).map((char, i) => `${chars[i]}${char}`))
}

// 助詞や語尾だけの一致で関係ないキーを出さないよう、ひらがなだけの組は軽く見る
const weight = (pair: string) => (/^[ぁ-ん]+$/.test(pair) ? 0.25 : 1)

export const search = (query: string, keys: readonly Key[] = KEYS): Key[] => {
  const exact = keys.filter(one => one.key.split(/ \/ | Enter/).includes(query.trim()))
  if (exact.length > 0) return exact

  const asked = [...pairs(query)]
  return keys.map((one, order) => {
    const want = pairs(one.want)
    const more = new Set(one.words.split(' ').flatMap(word => [...pairs(word)]))
    const vscode = pairs(one.vscode)
    const score = asked.reduce(
      (sum, pair) =>
        sum + weight(pair) * ((want.has(pair) ? 2 : 0) + (more.has(pair) ? 1.5 : 0) + (vscode.has(pair) ? 1 : 0)),
      0,
    )
    return { one, order, score }
  })
    .filter(hit => hit.score >= 1.5)
    .sort((a, b) => b.score - a.score || a.order - b.order)
    .slice(0, 3)
    .map(hit => hit.one)
}
