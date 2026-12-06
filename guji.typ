// 古籍（四庫）风格：140×190mm 半叶、四周双边、白口、单鱼尾、乌丝栏、
// 朱笔句读（九宫定位）、双行夹注（居中）、专名号 / 书名号 / 圈号朱色。
// 正文直接来自 `content/*.typ`；本文件只给参数。
#import "../tategaki/lib.typ": *
#import "content/book.typ": order

// 缺字矢量回退：字符 → SVG 源码的映射由**实例**提供（`glyphs/registry.typ`），
// 宏包只提供 `glyph-fallback` 这个机制；没登记的缺字照旧显示字体的 `.notdef`。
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
  yuwei: "single",
  jiehang: "wu",
  punctuation: "judou",
  paper-color: white,
  // 版心页码用汉字位值（47 → 四七），与目录页码同口径。
  page-numbering: "〇",
)
#let marks = guji-marks()

// ── 封面：题签 + 白文藏书印 ──
#{
  // 封面不画界行：界行由 `jiehang` 管（`book-args` 里是乌丝栏），`rules: false` 管不到。
  show: guji-book.with(..book-args, frame: none, banxin: false, rules: false, jiehang: none, punctuation: "modern")
  (
    guji-tiqian[四書章句集注],
    guji-seal-at("朱熹之印", kind: "baiwen", cols: 2, size: 2.4cm, x: 22mm, y: 118mm),
  ).join()
}
#pagebreak(to: "odd")

// ── 目录（上下两栏）──
#{
  show: guji-book.with(..book-args, juan: 1)
  // 条目严格落在界行上：每条正好占一个行送（行送 = 1.64 × 18pt，条目行厚 = 0.9em），
  // 所以条目间距 = 行送 − 条目行厚（内核 `outline(entry-leading:)`）。
  // 两带之间画一条细线（与界行同线型、墨色），两端顶格：从最外一条界行一直画到另一侧最外一条界行。
  // 内核 `columns` 的分隔线长度由两栏内容的横向范围决定（不顶格），所以这里不让它画线，
  // 只在分隔线位置登记一条满宽的前景 furniture（`guji-book` 的前景按页面坐标画）。
  // 内核仍只在相邻两栏都非空时才排分隔线，所以单栏 / 第二栏为空时照样不画线。
  set columns(axis: "inline", separator: layout(sz => {
    let g = guji-geom.get()
    let f = guji-frame-now(g)
    [#metadata((
      page: here().page(),
      kind: "line",
      x: f.xl,
      y: f.text-top + g.h / 2 - 0.2pt,
      body: box(width: f.xr - f.xl, height: 0.4pt, fill: black),
    )) <guji-furniture>]
    box(width: 0pt, height: 0pt)
  }))
  set outline(entry-leading: 1.64 * 18pt - 0.9 * 18pt)
  // 刻本目录有界行分格，条目之间留空白即可，不要引导点（标题在行首、页码在列底）。
  toc(title: "目　錄", count: 2, entry-spacing: auto, num: (n) => numbering("〇", n), offset: auto, fill: none)
}
#pagebreak(to: "odd")

// ── 正文 ──
#{
  show: guji-book.with(..book-args, juan: 1, page-offset: auto)
  [#metadata(none) #front-end]
  for (i, id) in order.enumerate() {
    if i > 0 { pagebreak() }
    load-source(read("content/" + id + ".typ"), marks)
  }
}

// ── 卷末：牌记 ──
#{
  show: guji-book.with(..book-args, juan: 2, page-offset: auto)
  pagebreak()
  guji-paiji("四書章句集注　大學中庸", cols: 2, size: 0.8em, double: true)
}
