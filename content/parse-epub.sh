#!/usr/bin/env bash
# parse-epub.sh —— 从《四書章句集注》EPUB 解析成 content/data.typ。
#
# 用法：
#   content/parse-epub.sh                  # 解析（默认 EPUB 在 ~/Downloads）
#   content/parse-epub.sh --epub 路径.epub # 指定 EPUB
#   content/parse-epub.sh --dump daxue     # 打印某章解析结果（kind<TAB>text）
#   content/parse-epub.sh --stats          # 每章块数 / 字数
#
# EPUB 结构（实测，子乌书简转的中华书局本）：
#   <h4>…</h4>                章（卷）标题，带注（跳过）
#   <p>…</p>                  段落；三種行内 span：
#     <span class="sgc-3">…</span>   集注（Z）
#     <span class="sgc-1">…</span>   篇题 / 小题（H）
#     <span class="sgc-2">…</span>   字号放大（无结构意义，按正文）
#   字与字之间有一个空格（扫描转换的产物），全部去掉。
#
# 输出块类型：
#   P  序 / 說 / 讀法 / 附錄正文（整段）
#   J  經文
#   H  篇题（學而第一、大學之類的 sgc-1 标题）
#   S  章旨（「右經一章…」「右傳之N章…」「右第N章…」）
#   T  章题（章旨后紧跟的「釋明明德。」）
#   Z  集注
#
# 输出：content/data.typ
#   #let chapters = ((id:, title:, kind: "xu"|"juan"|"appendix", blocks: ((k:,t:),…)), …)
set -uo pipefail

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT=$(cd "$HERE/.." && pwd)
EPUB="${HOME:-/root}/Downloads/四書章句集注 (朱熹) (z-library.sk, 1lib.sk, z-lib.sk).epub"
DUMP=""
STATS=0

for a in "$@"; do
  case "$a" in
    --epub) EPUB="__next__" ;;
    --dump) DUMP="__next__" ;;
    --stats) STATS=1 ;;
    -h|--help) sed -n '2,30p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) if [ "$EPUB" = "__next__" ]; then EPUB="$a"; elif [ "$DUMP" = "__next__" ]; then DUMP="$a"; else echo "不认识的参数：$a" >&2; exit 2; fi ;;
  esac
done

[ -f "$EPUB" ] || { echo "找不到 EPUB：$EPUB" >&2; exit 2; }
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
unzip -q -o "$EPUB" -d "$WORK" || { echo "解压失败" >&2; exit 2; }
TEXTDIR="$WORK/OEBPS/Text"
[ -d "$TEXTDIR" ] || { echo "EPUB 里没有 OEBPS/Text" >&2; exit 2; }

# id	文件名	标题	kind
SECTIONS=(
  "daxue-xu	Section0001.xhtml	大學章句序	xu"
  "daxue	Section0002.xhtml	大學章句	juan"
  "zhongyong-xu	Section0003.xhtml	中庸章句序	xu"
  "zhongyong	Section0004.xhtml	中庸章句	juan"
  "lunyu-xushuo	Section0005.xhtml	論語序說	xu"
  "dufa	Section0006.xhtml	讀論語孟子法	xu"
  "lunyu-1	Section0007.xhtml	論語集注卷一	juan"
  "lunyu-2	Section0008.xhtml	論語集注卷二	juan"
  "lunyu-3	Section0009.xhtml	論語集注卷三	juan"
  "lunyu-4	Section0010.xhtml	論語集注卷四	juan"
  "lunyu-5	Section0011.xhtml	論語集注卷五	juan"
  "lunyu-6	Section0012.xhtml	論語集注卷六	juan"
  "lunyu-7	Section0013.xhtml	論語集注卷七	juan"
  "lunyu-8	Section0014.xhtml	論語集注卷八	juan"
  "lunyu-9	Section0015.xhtml	論語集注卷九	juan"
  "lunyu-10	Section0018.xhtml	論語集注卷十	juan"
  "mengzi-xushuo	Section0019.xhtml	孟子序說	xu"
  "mengzi-1	Section0020.xhtml	孟子集注卷一	juan"
  "mengzi-2	Section0021.xhtml	孟子集注卷二	juan"
  "mengzi-3	Section0022.xhtml	孟子集注卷三	juan"
  "mengzi-4	Section0023.xhtml	孟子集注卷四	juan"
  "mengzi-5	Section0024.xhtml	孟子集注卷五	juan"
  "mengzi-6	Section0025.xhtml	孟子集注卷六	juan"
  "mengzi-7	Section0026.xhtml	孟子集注卷七	juan"
  "mengzi-8	Section0027.xhtml	孟子集注卷八	juan"
  "mengzi-9	Section0028.xhtml	孟子集注卷九	juan"
  "mengzi-10	Section0029.xhtml	孟子集注卷十	juan"
  "mengzi-11	Section0030.xhtml	孟子集注卷十一	juan"
  "mengzi-12	Section0032.xhtml	孟子集注卷十二	juan"
  "mengzi-13	Section0031.xhtml	孟子集注卷十三	juan"
  "mengzi-14	Section0033.xhtml	孟子集注卷十四	juan"
  "fulu	Section0034.xhtml	附錄	appendix"
  "dingben	Section0035.xhtml	四書章句集注定本辨	appendix"
)

# 解析一个 xhtml → kind<TAB>text 行
#
# 每个文件的 CSS 类号都是**重新编号**的（同一个 sgc-3 在甲文件是注、在乙文件是标题），
# 所以按**样式**判断：带 underline+red 的类 = 集注（Z）；带 #66FFFF/#FF00FF/120% 的类 = 篇题（H）。
# CSS 解析放在 bash 里（grep 规则块），比在 awk 里拆字符串好核对。
parse_one() { # $1=file  $2=kind
  local file="$1" kind="$2" css notecls headcls
  css=$(tr '\n' ' ' < "$file" | sed 's/.*<style[^>]*>//; s/<\/style>.*//')
  notecls=$(printf '%s' "$css" | tr '}' '\n' | grep -E 'underline.*red|red.*underline' | grep -o '\.sgc-[0-9]*' | sed 's/^\.//' | sort -u | tr '\n' ' ')
  headcls=$(printf '%s' "$css" | tr '}' '\n' | grep -E '#66FFFF|#FF00FF|120%' | grep -o '\.sgc-[0-9]*' | sed 's/^\.//' | sort -u | tr '\n' ' ')
  gawk -v kind="$kind" -v notecls="$notecls" -v headcls="$headcls" '
    function decode(s,   a, b, n) {
      gsub(/&amp;/, "\\&", s); gsub(/&lt;/, "<", s); gsub(/&gt;/, ">", s)
      gsub(/&quot;/, "\"", s); gsub(/&apos;/, "\x27", s); gsub(/&nbsp;/, " ", s)
      while (match(s, /&#x[0-9a-fA-F]+;/)) {
        a = substr(s, 1, RSTART - 1); b = substr(s, RSTART + RLENGTH)
        n = strtonum("0x" substr(s, RSTART + 3, RLENGTH - 4))
        s = a sprintf("%c", n) b
      }
      while (match(s, /&#[0-9]+;/)) {
        a = substr(s, 1, RSTART - 1); b = substr(s, RSTART + RLENGTH)
        s = a sprintf("%c", substr(s, RSTART + 2, RLENGTH - 3)) b
      }
      return s
    }
    function squash(s) { gsub(/[ \t\r\n\u3000]/, "", s); return s }
    function strip(s) { gsub(/<[^>]*>/, "", s); return s }
    function emit(k, t) { t = squash(t); if (t != "") print k "\t" t }
    BEGIN {
      RS = "\0"
      n = split(notecls, a, " "); for (i = 1; i <= n; i++) NOTE[a[i]] = 1
      n = split(headcls, a, " "); for (i = 1; i <= n; i++) HEAD[a[i]] = 1
    }
    {
      html = $0
      # ── 1. h4 里的注（「大學章句」后的「大，舊音泰」）──
      if (match(html, /<h4[^>]*>/)) {
        h = substr(html, RSTART)
        q = index(h, "</h4>"); if (q > 0) h = substr(h, 1, q - 1)
        while (match(h, /<span class="sgc-[0-9]+">/)) {
          c = substr(h, RSTART + 13, RLENGTH - 15)
          h = substr(h, RSTART + RLENGTH)
          q = index(h, "</span>"); if (q == 0) break
          if (c in NOTE) emit("Z", decode(strip(substr(h, 1, q - 1))))
          h = substr(h, q + 7)
        }
      }
      # ── 2. 段落 ──
      if (match(html, /<body>/)) html = substr(html, RSTART + 6)
      while (match(html, /<p[^>]*>/)) {
        ptag = substr(html, RSTART, RLENGTH)
        html = substr(html, RSTART + RLENGTH)
        j = index(html, "</p>"); if (j == 0) break
        block = substr(html, 1, j - 1)
        html = substr(html, j + 4)
        pnote = 0
        if (match(ptag, /class="sgc-[0-9]+"/)) {
          pc = substr(ptag, RSTART + 7, RLENGTH - 8)
          if (pc in NOTE) pnote = 1
        }
        if (pnote) { emit("Z", decode(strip(block))); continue }
        out = ""; rest = block
        while (match(rest, /<span class="sgc-[0-9]+">/)) {
          c = substr(rest, RSTART + 13, RLENGTH - 15)
          out = out substr(rest, 1, RSTART - 1)
          if (c in NOTE) out = out "\nZ\t"
          else if (c in HEAD) out = out "\nH\t"
          rest = substr(rest, RSTART + RLENGTH)
        }
        out = out rest
        gsub(/<\/span>/, "\n", out)
        gsub(/<br[ ]*\/?>/, "\n", out)
        out = decode(strip(out))
        n = split(out, lines, "\n")
        for (s = 1; s <= n; s++) {
          line = lines[s]
          if (line ~ /^Z\t/) { emit("Z", substr(line, 3)); continue }
          if (line ~ /^H\t/) { emit("H", substr(line, 3)); continue }
          # 篇题：「梁惠王章句上」这种短句，紧跟一条「凡…章。」的注
          if (s == 1 && n >= 2 && lines[2] ~ /^Z\t凡/ && length(squash(line)) <= 9) {
            emit("H", line); continue
          }
          emit((kind == "xu" || kind == "appendix") ? "P" : "J", line)
        }
      }
    }
  ' "$file"
}
# 後處理：章旨 / 章题
post() {
  gawk -F'\t' '
    function emit(k, t) { print k "\t" t; prev = k }
    {
      k = $1; t = $2
      # 章旨：「右經一章…」「右傳之N章…」「右第N章…」
      if (k == "J" && t ~ /^右(經|傳之|第)/) {
        i = index(t, "。")
        if (i > 0) {
          emit("S", substr(t, 1, i))
          rest = substr(t, i + 1)
          if (rest != "") {
            if (rest ~ /^釋[^，。；：？！「」]{1,8}。$/) emit("T", rest); else emit("J", rest)
          }
        } else { emit("S", t) }
        next
      }
      # 章题：章旨后紧跟的短句
      if (k == "J" && prev == "S" && t ~ /^釋[^，。；：？！「」]{1,8}。$/) { emit("T", t); next }
      emit(k, t)
    }'
}

if [ "$DUMP" != "" ]; then
  for row in "${SECTIONS[@]}"; do
    IFS=$'\t' read -r id file title kind <<< "$row"
    [ "$id" = "$DUMP" ] || continue
    parse_one "$TEXTDIR/$file" "$kind" | post
    exit 0
  done
  echo "没有这一章：$DUMP（可选：$(printf '%s ' "${SECTIONS[@]%%$'\t'*}"))" >&2
  exit 2
fi

if [ "$STATS" -eq 1 ]; then
  total=0
  for row in "${SECTIONS[@]}"; do
    IFS=$'\t' read -r id file title kind <<< "$row"
    parse_one "$TEXTDIR/$file" "$kind" | post > "$WORK/$id.tsv"
    awk -F'\t' -v id="$id" -v title="$title" '
      { n[$1]++; c[$1] += length($2); tot += length($2) }
      END {
        printf "%-12s %-16s J %4d/%7d Z %4d/%7d S %3d T %2d H %2d P %3d/%6d  共 %7d 字\n",
          id, title, n["J"], c["J"], n["Z"], c["Z"], n["S"], n["T"], n["H"], n["P"], c["P"], tot
      }' "$WORK/$id.tsv"
    total=$((total + $(awk -F'\t' '{s += length($2)} END {print s}' "$WORK/$id.tsv")))
  done
  echo "合计 $total 字"
  exit 0
fi

# 写 data.typ
DATA="$HERE/data.typ"
{
  echo "// 由 content/parse-epub.sh 从 EPUB 解析生成，请勿手改。"
  echo "// 章顺序 / 标题见 parse-epub.sh 的 SECTIONS。"
  echo "//"
  echo "// 块类型：P 序/說正文，J 經文，H 篇题（學而第一），S 章旨（右經一章…），"
  echo "//         T 章题（釋明明德。），Z 集注。"
  echo "#let chapters = ("
  for row in "${SECTIONS[@]}"; do
    IFS=$'\t' read -r id file title kind <<< "$row"
    parse_one "$TEXTDIR/$file" "$kind" | post > "$WORK/$id.tsv"
    echo "  ("
    echo "    id: \"$id\","
    echo "    title: \"$title\","
    echo "    kind: \"$kind\","
    echo "    blocks: ("
    awk -F'\t' '
      {
        k = $1; t = $2
        gsub(/\\/, "\\\\", t); gsub(/"/, "\\\"", t)
        printf "      (k: \"%s\", t: \"%s\"),\n", k, t
      }' "$WORK/$id.tsv"
    echo "    ),"
    echo "  ),"
  done
  echo ")"
} > "$DATA"

echo "写出 $DATA（$(grep -c '(k: ' "$DATA") 块，$(wc -c < "$DATA") 字节）" >&2
