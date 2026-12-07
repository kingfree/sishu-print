// 日式（JLReq）竖排：A5、右綴じ、割注（无括号）、黑体标题、目次。
// 正文直接来自 `content/*.typ`；本文件只给参数。
#import "../tategaki/lib.typ": *
#import "content/book.typ": order

// 缺字矢量回退：字符 → SVG 源码的映射由**实例**提供（`glyphs/registry.typ`），
// 宏包只提供 `glyph-fallback` 这个机制；没登记的缺字照旧显示字体的 `.notdef`。
#import "glyphs/registry.typ": glyph-registry
#show: glyph-fallback.with(registry: glyph-registry)

#let book-args = (
  paper: "a5",
  font-size: 10pt,
  chars-per-line: 45,
  lines: 17,
  line-pitch: 1.71,
  title: [四書章句集注],
  font: ("Harano Aji Mincho", "Noto Serif JP"),
)
#let marks = ja-marks()

#{
  show: ja-book.with(..book-args, header: none, number: false)
  cover()
}

#{
  show: ja-book.with(..book-args, header: none, number: false)
  // 空白页要跟本书同尺寸：pagebreak 必须放在版式作用域里。
  pagebreak(to: "odd")
  set columns(axis: "inline")
  toc(title: "目　次", count: 2, offset: auto)
}

#{
  show: ja-book.with(..book-args, header: none, number: true, page-offset: auto)
  pagebreak(to: "odd")
  [#metadata(none) #front-end]
  for (i, id) in order.enumerate() {
    if i > 0 { pagebreak() }
    load-source(read("content/" + id + ".typ"), marks)
  }
}
