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

// ── 目录（上下两栏）──
#{
  show: guji-book.with(..book-args, juan: 1)
  // 空白页要跟本书同尺寸：pagebreak 必须放在版式作用域里（放在外面时空白页用默认页面样式）。
  pagebreak(to: "odd")
  // 条目严格落在界行上：每条正好占一个行送（行送 = 1.64 × 18pt，条目行厚 = 0.9em），
  // 所以条目间距 = 行送 − 条目行厚（内核 `outline(entry-leading:)`）。
  // 两带之间画一条细线（与界行同线型、墨色），两端顶格：从最外一条界行一直画到另一侧最外一条界行。
  // 分隔线直接交给内核画：两带都非空时内核在每一页的两带之间各排一条，
  // 长度取两带内容的范围（转置空间里沿厚度方向 = 页面横向）。
  // 旧实现用 `layout()` 登记前景 furniture，但分隔线里的 `here().page()` 恒为创建处
  // （内核用 `Locator::root()` 排分隔线），所以只有第一页画得出来。
  set columns(axis: "inline", separator: box(width: 0.4pt, height: 100%, fill: black))
  set outline(entry-leading: 1.64 * 18pt - 0.9 * 18pt)
  // 刻本目录有界行分格，条目之间留空白即可，不要引导点（标题在行首、页码在列底）。
  toc(title: "目　錄", count: 2, entry-spacing: auto, num: (n) => numbering("〇", n), offset: auto, fill: none)
}

// ── 正文 ──
#{
  show: guji-book.with(..book-args, juan: 1, page-offset: auto)
  pagebreak(to: "odd")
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
