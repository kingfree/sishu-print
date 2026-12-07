// 古籍（四庫）风格：140×190mm 半叶、四周双边、白口、单鱼尾、乌丝栏、
// 朱笔句读（九宫定位）、双行夹注（居中）、专名号 / 书名号 / 圈号朱色。
// 正文直接来自 `content/*.typ`；本文件只给参数。
#import "../tategaki/lib.typ": *
#import "content/book.typ": order

#import "glyphs/registry.typ": glyph-registry
#show: glyph-fallback.with(registry: glyph-registry)

#let book-args = (
  paper: (140mm, 190mm),
  font-size: 18pt,
  chars-per-line: 25,
  lines: 10,
  line-pitch: 1.64,
  font: guji-fonts,
  title: [四書章句集注],
  frame: "double",
  banxin: "baikou",
  yuwei: "double",
  // 版心分两部分：两个鱼尾之间放书名，下鱼尾以下放卷次（章节）、篇名、页码。
  // 上比 / 中比按「书名一块 + 卷次篇名页码一块」重定（中段只放书名，下段放其余三项）。
  banxin-layout: "lower",
  upper-ratio: 0.2,
  middle-ratio: 0.32,
  jiehang: "wu",
  punctuation: "judou",
  paper-color: white,
  // 版心页码用汉字位值（47 → 四七），与目录页码同口径。
  page-numbering: "〇",
)
#let marks = guji-marks(colors: siku-colors())

// ── 封面：题签 + 白文藏书印 ──
#{
  // 封面不画界行：界行由 `jiehang` 管（`book-args` 里是乌丝栏），`rules: false` 管不到。
  show: guji-book.with(..book-args, frame: none, banxin: false, rules: false, jiehang: none, punctuation: "modern")
  (
    guji-tiqian[四書章句集注],
    guji-seal-at("朱熹之印", kind: "baiwen", cols: 2, size: 2.4cm, x: 22mm, y: 118mm),
  ).join()
}

// ── 目录（上下两栏）──
#{
  show: guji-book.with(..book-args, juan: auto, pianming: auto)
  // 空白页要跟本书同尺寸：pagebreak 必须放在版式作用域里（放在外面时空白页用默认页面样式）。
  pagebreak(to: "odd")
  // 条目严格落在界行上：每条正好占一个行送（行送 = 1.64 × 18pt）。条目外层的 `box` 按**外层字号**
  // 取行厚（实测 1em = 18pt），0.9em 的文字在行盒里居中；所以条目间距 = 行送 − 1em（内核
  // `outline(entry-leading:)`）。间距若按 0.9em 算，列距会变成 31.32pt、每列比界行偏 1.8pt。
  // 两带之间的分隔线由 `guji-book` 的**前景**画：位置取本页下栏起点减半个栏间距，
  // 长度按版框内缘画满（与界行一样顶格）。内核 `columns` 的分隔线长度只取两带内容的
  // 范围，两侧会留空，所以这里不用它。
  set columns(axis: "inline")
  set outline(entry-leading: 1.64 * 18pt - 18pt)
  // 刻本目录有界行分格，条目之间留空白即可，不要引导点（标题在行首、页码在列底）。
  // `gutter: 0pt` + `lead: 0.75em`：两带相接，每个条目行首加 0.75em、行尾减同样量（行长度
  // 不变），于是上栏文字离版心上缘、下栏文字离分隔线都是 0.75em，分隔线两侧的空白也相等。
  toc(title: "目　錄", count: 2, gutter: 0pt, lead: 0.75em, entry-spacing: auto, num: (n) => numbering("〇", n), offset: auto, fill: none)
}

// ── 正文 ──
#{
  show: guji-book.with(..book-args, juan: auto, pianming: auto, page-offset: auto)
  pagebreak(to: "odd")
  [#metadata(none) #front-end]
  for (i, id) in order.enumerate() {
    if i > 0 { pagebreak() }
    load-source(read("content/" + id + ".typ"), marks)
  }
}

// ── 卷末：牌记 ──
#{
  show: guji-book.with(..book-args, juan: auto, pianming: auto, page-offset: auto)
  pagebreak()
  guji-paiji("四書章句集注　大學中庸", cols: 2, size: 0.8em, double: true)
}
