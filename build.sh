#!/usr/bin/env bash
# build.sh —— 一条命令重出五份 PDF（四份竖排 guji / tw / ja / zh + 横排 heng，
# 外加每份前 3 页的预览 PNG）。
#
#   ./build.sh            # 用仓库外的竖排内核：../bin/typst-vertical.exe
#   BIN=/path/to/typst ./build.sh
set -euo pipefail

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT=$(cd "$HERE/.." && pwd) # vt/（tategaki 与 bin 的上一级）

BIN="${BIN:-$ROOT/bin/typst-vertical.exe}"
if [ ! -x "$BIN" ]; then
  BIN=$(command -v typst-vertical || command -v typst || true)
fi
[ -n "$BIN" ] || { echo "找不到竖排 typst：用 BIN=… 指定（~/.cargo/bin/typst.exe 是上游版，没有竖排）" >&2; exit 2; }

FONTS=(--font-path ../tategaki/bench/fonts)
[ -d "$ROOT/fonts-local" ] && FONTS+=(--font-path ../fonts-local)

cd "$HERE"
mkdir -p out preview

for s in guji tw ja zh heng; do
  echo "== $s =="
  "$BIN" compile "$s.typ" "out/$s.pdf" --root .. "${FONTS[@]}"
  # 预览：前 3 页（便于核对；整本核对用 check.sh + 逐页渲染）
  "$BIN" compile "$s.typ" "preview/$s-{p}.png" --format png --ppi 150 --root .. "${FONTS[@]}" --pages 1-3
  pdfinfo "out/$s.pdf" | awk '/^Pages:/{printf "  %s 页\n", $2}'
done

echo
echo "输出：out/{guji,tw,ja,zh,heng}.pdf + preview/{guji,tw,ja,zh,heng}-{1,2,3}.png"
echo "自检：./check.sh"
