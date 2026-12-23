#!/bin/sh
# 拡張機能の検査・テストと、2 つの一覧（Claude Code 側・Neovim 側）が同じかの確認
set -eu
cd "$(dirname "$0")/.."
claude plugin validate .
claude plugin test .
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
grep "^  { id: '" hooks/keys.ts | sed -E "s/^.* key: '([^']*)', want: '([^']*)'.*/\1|\2/" > "$tmp/claude"
sed -n '/^local KEYS = {/,/^}/p' nvim/nvim-coach.lua | grep '^  { "' | sed -E 's/^  \{ "(([^"\\]|\\.)*)", "(([^"\\]|\\.)*)".*/\1|\3/; s/\\"/"/g' > "$tmp/nvim"
[ "$(wc -l < "$tmp/claude")" -eq 30 ]
diff "$tmp/claude" "$tmp/nvim"
echo '一覧は一致しています（30 項目）'
