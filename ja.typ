// 日式（JLReq）竖排：A5、右綴じ、割注（无括号）、黑体标题、目次。
// 正文直接来自 `content/*.typ`；本文件只给参数。
#import "../tategaki/lib.typ": *
#import "content/book.typ": order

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
#pagebreak(to: "odd")

#{
  show: ja-book.with(..book-args, header: none, number: false)
  toc(title: "目　次", count: 2, axis: "inline", offset: auto)
}
#pagebreak(to: "odd")

#{
  show: ja-book.with(..book-args, header: none, number: true, page-offset: auto)
  [#metadata(none) #front-end]
  for (i, id) in order.enumerate() {
    if i > 0 { pagebreak() }
    load-source(read("content/" + id + ".typ"), marks)
  }
}
