#!/bin/sh
# Neovim の早見表と Claude Code の拡張機能をまとめて入れる。何度実行してもよい。
set -eu

here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

if ! command -v nvim >/dev/null 2>&1; then
  printf '%s\n' 'Neovim がありません。先に入れてください: brew install neovim' >&2
  exit 1
fi
info=$(nvim --headless -u NONE -i NONE -c 'lua io.write(vim.fn.has("nvim-0.9"), "\n", vim.fn.stdpath("config"))' -c 'qa!')
if [ "$(printf '%s\n' "$info" | sed -n 1p)" != 1 ]; then
  printf '%s\n' 'Neovim 0.9 以上が必要です: brew upgrade neovim' >&2
  exit 1
fi
target="$(printf '%s\n' "$info" | sed -n 2p)/plugin/nvim-coach.lua"

if [ -L "$target" ]; then
  printf 'Neovim: リンクで導入済み（%s）\n' "$target"
elif [ -e "$target" ] && ! head -n 1 "$target" | grep -q '^-- nvim-coach:'; then
  printf 'Neovim: 同じ名前の別のファイルがあるため中止しました（%s）\n' "$target" >&2
  exit 1
else
  mkdir -p "$(dirname "$target")"
  cp "$here/nvim/nvim-coach.lua" "$target"
  printf 'Neovim: 早見表を入れました（%s）\n' "$target"
fi

if command -v claude >/dev/null 2>&1; then
  claude plugin marketplace add "$here"
  claude plugin install nvim-coach@nvim-coach
else
  printf '%s\n' 'Claude Code: 見つからないので飛ばしました（Neovim だけで使えます）'
fi
printf '%s\n' '完了。nvim を起動すると、画面の下に早見表が出ます。'
