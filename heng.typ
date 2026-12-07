// 大陆横排本：GB/T 15834 标点、集注作脚注（按页重新编号）、引文整段缩进、正度 16 开。
// 正文直接来自 `content/*.typ`；本文件只给参数。
#import "../tategaki/lib.typ": *
#import "content/book.typ": order
#import "glyphs/registry.typ": glyph-registry

#let marks = heng-marks(colors: siku-colors())
#let book-args = (glyph-registry: glyph-registry)

// ── 封面 ────────────────────────────────────────────────────────────────────
#{ heng-book(..book-args, number: false, align(center, cover(lead: 0mm))) }

// ── 目录（typst 默认 outline：引导点 + 页码右对齐）────────────────────────────
#{
  heng-book(..book-args, number: false, {
    // 空白页要跟本书同尺寸：pagebreak 必须放在版式作用域里。
    pagebreak(to: "odd")
    show outline.entry: heng-outline-entry
    outline(title: [目　錄])
  })
}

// ── 正文 ────────────────────────────────────────────────────────────────────
#{
  heng-book(..book-args, {
    pagebreak(to: "odd")
    [#metadata(none) #front-end]
    for (i, id) in order.enumerate() {
      if i > 0 { pagebreak() }
      load-source(read("content/" + id + ".typ"), marks)
    }
  })
}
