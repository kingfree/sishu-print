#!/usr/bin/env bash
# check.sh —— 交付前自检（shell + poppler 的 pdftotext / pdfinfo / pdffonts；另需 gawk / join / awk / sed）。
#
#   ./check.sh
#
# 为什么用「字符多重集」比对：竖排 PDF 的文字抽取顺序是**按行（y）**的，同一列的相邻字
# 会被别的列隔开，所以没法直接做连续子串匹配。改成比对**每个字出现多少次**：
#   - content 里的字在 PDF 里一个都不能少（missing 必须为空）；
#   - PDF 里多出来的字只应该是柱 / 版心 / 页码 / 题签 / 牌记这类版式文字。
# 这既能查出丢段落的排版 bug，也能说明五份的正文是同一份数据。
#
# 检查项：
#   1) 页数 / 页面尺寸；
#   2) 字体是否嵌入（pdffonts 的 emb 列必须全是 yes）；
#   3) 缺字（content → PDF）；
#   4) 多出来的字（PDF → content），人工确认只有版式文字。
set -uo pipefail

# 字符级比对依赖 UTF-8 locale（gawk 的 length / substr 按字符而不是字节）。
case "${LC_ALL:-${LANG:-}}" in
  *UTF-8* | *utf8* | *utf-8*) ;;
  *)
    for l in C.UTF-8 C.utf8 en_US.UTF-8; do
      if locale -a 2>/dev/null | grep -qi "^$l$"; then export LC_ALL="$l"; break; fi
    done
    ;;
esac

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
OUT="$HERE/out"

[ -s "$OUT/guji.pdf" ] || { echo "先跑 build.sh" >&2; exit 2; }

# 登记了 SVG 矢量回退的私用区字符：PDF 里是矢量轮廓，pdftotext 抽不出文本，
# 所以不参与字符多重集比对（字形方向与落位见 glyphs/README.md §7–§8）。
pua=$(gawk 'match($0, /\\u\{[0-9A-Fa-f]+\}/) {
  printf "%c", strtonum("0x" substr($0, RSTART + 3, RLENGTH - 4))
}' "$HERE/glyphs/registry.typ")

strip() {
  gawk -v pua="$pua" '{
    if (pua != "") gsub("[" pua "]", "")
    gsub(/[。？！，、；：「」『』《》〈〉（）【】〔〕〖〗｛｝“”‘’—…·﹏⁠]/, "")
    gsub(/[ \t\r\n　]/, "")
    printf "%s", $0
  }'
}

freq() {
  gawk '{
    for (i = 1; i <= length($0); i++) { c = substr($0, i, 1); a[c]++ }
  } END { for (k in a) printf "%s\t%d\n", k, a[k] }'
}

echo "== 页面 =="
for s in guji tw ja zh heng; do
  printf '%-5s %s 页  %s\n' "$s" \
    "$(pdfinfo "$OUT/$s.pdf" | awk '/^Pages:/{print $2}')" \
    "$(pdfinfo "$OUT/$s.pdf" | awk '/^Page size:/{printf "%.1f × %.1f mm", $3*25.4/72, $5*25.4/72}')"
done

echo
echo "== 字体嵌入（emb 列必须全是 yes）=="
for s in guji tw ja zh heng; do
  bad=$(pdffonts "$OUT/$s.pdf" | awk 'NR>2 && NF>=6 { if ($(NF-4) != "yes") print }' | wc -l)
  list=$(pdffonts "$OUT/$s.pdf" | awk 'NR>2 && NF>=6 { printf "%s ", $1 }' | tr -d '\r')
  printf '%-5s 未嵌入 %s 个；%s\n' "$s" "$bad" "$list"
done

# 期望文本：content/*.typ 的正文全文（源文件本身就是 typst 标记，去掉标记与注释即可）。
: > /tmp/sishu-expect.txt
for f in "$HERE"/content/*.typ; do
  [ "$(basename "$f")" = "book.typ" ] && continue
  sed -e 's|//.*$||' \
      -e 's|#linebreak()||g' -e 's|#h(1fr)||g' \
      -e 's|#yinzhu\[||g' -e 's|#jiao\[||g' -e 's|#zhi\[||g' -e 's|#ji\[||g' \
      -e 's|#zhu\[||g' -e 's|#yin\[||g' -e 's|#u\[||g' \
      -e 's|\[||g' -e 's|\]||g' \
      -e 's|^=* ||' "$f" | strip >> /tmp/sishu-expect.txt
done
freq < /tmp/sishu-expect.txt | sort > /tmp/sishu-expect.freq
expect_chars=$(awk -F'\t' '{s += $2} END {print s}' /tmp/sishu-expect.freq)

echo
echo "== 缺字 / 多字（content 共 $expect_chars 个正文字；不含 ${#pua} 个矢量回退码位）=="
missing_total=0
for s in guji tw ja zh heng; do
  pdftotext -enc UTF-8 "$OUT/$s.pdf" /tmp/sishu-$s.txt 2>/dev/null
  strip < /tmp/sishu-$s.txt > /tmp/sishu-$s.flat
  freq < /tmp/sishu-$s.flat | sort > /tmp/sishu-$s.freq
  missing=$(join -t $'\t' -j 1 -a 1 -e 0 -o 0,1.2,2.2 /tmp/sishu-expect.freq /tmp/sishu-$s.freq 2>/dev/null |
    awk -F'\t' '$2 > $3 { printf "%s×%d ", $1, $2 - $3; m += $2 - $3 } END { printf "\t%d", m }')
  miss_n=$(printf '%s' "$missing" | awk -F'\t' '{print $NF}')
  miss_chars=$(printf '%s' "$missing" | awk -F'\t' '{print $1}')
  extra=$(join -t $'\t' -j 1 -a 2 -e 0 -o 0,1.2,2.2 /tmp/sishu-expect.freq /tmp/sishu-$s.freq 2>/dev/null |
    awk -F'\t' '$3 > $2 { printf "%s×%d ", $1, $3 - $2 }')
  missing_total=$((missing_total + miss_n))
  printf '%-5s 缺 %s 个字%s；多：%s\n' "$s" "$miss_n" "${miss_chars:+（$miss_chars）}" "${extra:-（无）}"
done

echo
if [ "$missing_total" -eq 0 ]; then
  echo "五份 PDF 都完整包含 content 的全部正文（无缺字）"
  exit 0
else
  echo "有缺字，见上面"
  exit 1
fi
