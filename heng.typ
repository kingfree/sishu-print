// 大陆横排本：GB/T 15834 标点、集注作脚注（按页重新编号）、引文整段缩进、正度 16 开。
// 正文直接来自 `content/*.typ`；本文件只给参数。
#import "../tategaki/lib.typ": *
#import "content/book.typ": order

#let marks = heng-marks()

#{
  show: heng-book.with(number: false)
  align(center, cover(lead: 0mm))
}
#pagebreak(to: "odd")

#{
  show: heng-book.with(number: false)
  toc(title: "目　錄", count: 1, offset: auto)
}
#pagebreak(to: "odd")

#{
  show: heng-book.with()
  [#metadata(none) #front-end]
  for (i, id) in order.enumerate() {
    if i > 0 { pagebreak() }
    load-source(read("content/" + id + ".typ"), marks)
  }
}
