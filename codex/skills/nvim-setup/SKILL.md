---
name: nvim-setup
description: Neovimの画面の下にショートカットの早見表を出す設定を入れる・最新にする・削除する。「Neovimの早見表を入れて」「早見表を消して」と頼まれたときに使う。
---

# Neovimに早見表を入れる

このSKILL.mdから見て`../../../nvim/nvim-coach.lua`にある1ファイルを使う。以下の`<lua>`は、その絶対パスに置き換える。

- 入れる・最新にする: `nvim -l <lua> setup`
- 削除する（はっきり頼まれたときだけ）: `nvim -l <lua> remove`

Neovimの設定フォルダに書き込むので、サンドボックスで止められたときは、承認を求めて実行し直す。
出た文をそのまま伝える。ほかの設定ファイルは変更しない。`nvim`が見つからなければ、`brew install neovim`を案内して終える。
