#!/bin/sh
# Neovim の早見表と、Claude Code・Codex の拡張機能をまとめて入れる。何度実行してもよい。
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

if ! command -v nvim >/dev/null 2>&1; then
  printf '%s\n' 'Neovim がありません。先に入れてください: brew install neovim' >&2
  exit 1
fi
if [ "$(nvim --headless -u NONE -i NONE -c 'lua io.write(vim.fn.has("nvim-0.9"))' -c 'qa!')" != 1 ]; then
  printf '%s\n' 'Neovim 0.9 以上が必要です: brew upgrade neovim' >&2
  exit 1
fi
nvim -l "$here/nvim/nvim-coach.lua" setup

if command -v claude >/dev/null 2>&1; then
  claude plugin marketplace add "$here"
  claude plugin install nvim-coach@nvim-coach
else
  printf '%s\n' 'Claude Code: 見つからないので飛ばしました'
fi
if command -v codex >/dev/null 2>&1; then
  codex plugin marketplace add "$here"
  codex plugin add nvim-coach@nvim-coach
else
  printf '%s\n' 'Codex: 見つからないので飛ばしました'
fi
printf '%s\n' '完了。nvim を起動すると、画面の下に早見表が出ます。'
