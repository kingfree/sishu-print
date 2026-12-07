// 港台（CLReq / 教育部《重訂標點符號手冊》）竖排：真标点、单行小注、仿宋标题。
// 正文直接来自 `content/*.typ`；本文件只给参数。
#import "../tategaki/lib.typ": *
#import "content/book.typ": order

// 缺字矢量回退：字符 → SVG 源码的映射由**实例**提供（`glyphs/registry.typ`），
// 宏包只提供 `glyph-fallback` 这个机制；没登记的缺字照旧显示字体的 `.notdef`。
#import "glyphs/registry.typ": glyph-registry
#show: glyph-fallback.with(registry: glyph-registry)

#let book-args = (
  paper: "a5",
  font-size: 10.5pt,
  chars-per-line: 43,
  lines: 16,
  line-pitch: 1.73,
  title: [四書章句集注],
  font: ("Noto Serif CJK TC",),
  punct-adjust: "solid",
  justify: false,
)
#let marks = tw-marks()

#{
  show: tw-book.with(..book-args, header: none, footer: none)
  cover()
}

#{
  show: tw-book.with(..book-args, header: none, footer: none)
  // 空白页要跟本书同尺寸：pagebreak 必须放在版式作用域里。
  pagebreak(to: "odd")
  set columns(axis: "inline")
  toc(title: "目　錄", count: 2, offset: auto)
}

#{
  show: tw-book.with(
    ..book-args,
    header-odd: context current-heading(),
    header-even: [四書章句集注],
    page-offset: auto,
  )
  pagebreak(to: "odd")
  [#metadata(none) #front-end]
  for (i, id) in order.enumerate() {
    if i > 0 { pagebreak() }
    load-source(read("content/" + id + ".typ"), marks)
  }
}
