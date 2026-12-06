// 港台（CLReq / 教育部《重訂標點符號手冊》）竖排：真标点、单行小注、仿宋标题。
// 正文直接来自 `content/*.typ`；本文件只给参数。
#import "../tategaki/lib.typ": *
#import "content/book.typ": order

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
#pagebreak(to: "odd")

#{
  show: tw-book.with(..book-args, header: none, footer: none)
  toc(title: "目　錄", count: 2, axis: "inline", offset: auto)
}
#pagebreak(to: "odd")

#{
  show: tw-book.with(
    ..book-args,
    header-odd: context current-heading(),
    header-even: [四書章句集注],
    page-offset: auto,
  )
  [#metadata(none) #front-end]
  for (i, id) in order.enumerate() {
    if i > 0 { pagebreak() }
    load-source(read("content/" + id + ".typ"), marks)
  }
}
