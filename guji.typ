// 古籍（四庫）风格：140×190mm 半叶、四周双边、白口、单鱼尾、乌丝栏、
// 朱笔句读（九宫定位）、双行夹注（居中）、专名号 / 书名号 / 圈号朱色。
// 正文直接来自 `content/*.typ`；本文件只给参数。
#import "../tategaki/lib.typ": *
#import "content/book.typ": order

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
)
#let marks = guji-marks()

// ── 封面：题签 + 白文藏书印 ──
#{
  show: guji-book.with(..book-args, frame: none, banxin: false, rules: false, punctuation: "modern")
  (
    guji-tiqian[四書章句集注],
    guji-seal-at("朱熹之印", kind: "baiwen", cols: 2, size: 2.4cm, x: 22mm, y: 118mm),
  ).join()
}
#pagebreak(to: "odd")

// ── 目录（上下两栏）──
#{
  show: guji-book.with(..book-args, juan: 1)
  // 刻本目录条目一字一格紧排（`entry-spacing: 0pt`）；不给则按行送落在界行上、多一页。
  toc(title: "目　錄", count: 2, axis: "inline", entry-spacing: 0pt, num: (n) => numbering("一", n), offset: auto)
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
