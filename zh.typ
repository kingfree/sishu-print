// 中华书局式繁体竖排（「新編諸子集成」版式）：大 32 开、**单行小注**、引文单元低 3 格、
// 书眉 / 页码在版心外、无版框界行。
//
// 正文直接来自 `content/*.typ`（`load-source` 求值，`#zhu` / `#yin` / `#u` 由 `zh-marks` 提供）；
// 本文件只给参数。
#import "../tategaki/lib.typ": *
#import "content/book.typ": order

#let book-args = (
  paper: "d32",
  font-size: 11pt,
  chars-per-line: 41,
  lines: 17,
  line-pitch: 1.55,
  title: [四書章句集注],
)
#let marks = zh-marks()

// ── 封面 ────────────────────────────────────────────────────────────────────
#{
  show: zh-book.with(..book-args, header-odd: none, header-even: none, number: false)
  cover()
}
#pagebreak(to: "odd")

// ── 目录（上下两栏；条目按文档自然顺序，页码与正文一致）──────────────────────
#{
  show: zh-book.with(..book-args, header-odd: none, header-even: none, number: false)
  toc(title: "目　錄", count: 2, axis: "inline", num: cn-pos, offset: auto)
}
#pagebreak(to: "odd")

// ── 正文 ────────────────────────────────────────────────────────────────────
#{
  show: zh-book.with(
    ..book-args,
    header-odd: context current-heading(),
    header-even: [四書章句集注],
    numbering: cn-pos,
    page-offset: auto,
  )
  [#metadata(none) #front-end]
  for (i, id) in order.enumerate() {
    if i > 0 { pagebreak() }
    load-source(read("content/" + id + ".typ"), marks)
  }
}
