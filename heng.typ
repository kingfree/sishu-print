// 大陆横排本：GB/T 15834 标点、集注作脚注（按页重新编号）、引文整段缩进、正度 16 开。
//
// 横排**不是** tategaki 宏包的范围（宏包只做通用竖排），所以这一份自带版面设置；
// 只从宏包取与方向无关的通用件：标记件（引文缩进 / 专名号）、缺字矢量回退、标题拆注。
// 目录用 typst 默认的 `outline`（页码右对齐），只在 `outline.entry` 上把标题里的注去掉。
#import "../tategaki/lib.typ": *
#import "content/book.typ": order

#let paper = (185mm, 260mm)
#let margin = (top: 22mm, bottom: 22mm, inside: 20mm, outside: 18mm)
#let fs = 10.5pt
#let fonts = ("Noto Serif SC", "Source Han Serif SC", "Noto Serif CJK SC", "SimSun", "Noto Serif CJK TC")

/// 源文档标记：`#zhu` / `#yin` / `#u` 的实现。
#let marks = source-marks(
  note: (b) => as-note(context {
    if in-heading.get() {
      // 标题体里的注（卷题的注）：紧跟标题下面的小字，不作脚注。
      text(size: 0.85em, b)
    } else {
      footnote(text(size: 0.85em, b))
    }
  }),
  quote: (b) => quote-block(b, cells: 3),
  xian: (b) => xian-mark(b),
)

/// 版面：正度 16 开、段间距略大于行间距、脚注按页重新编号。
#let heng-setup(number: true, body) = {
  set page(
    width: paper.at(0),
    height: paper.at(1),
    margin: margin,
    numbering: if number { "1" } else { none },
    number-align: center,
  )
  set text(font: fonts, lang: "zh", region: "CN", size: fs)
  set par(leading: 0.9em, spacing: 1.3em, justify: true, first-line-indent: 0em)
  set footnote(numbering: "1", reset: "page")
  show: glyph-fallback.with(registry: glyph-registry)
  show heading: it => heading-rule(it, base: fs, size: 1.7em, sub-size: 1.2em, after: 0.6em)
  body
}

// ── 封面 ────────────────────────────────────────────────────────────────────
#{ heng-setup(number: false, align(center, cover(lead: 0mm))) }
#pagebreak(to: "odd")

// ── 目录（typst 默认 outline：引导点 + 页码右对齐）────────────────────────────
#{
  heng-setup(number: false, {
    // 目录条目只取标题文字（源文件里标题体可能带 `#zhu` 注），页码与正文一致地从 1 起。
    show outline.entry: it => context {
      let hits = query(<tategaki-front-end>)
      let off = if hits.len() == 0 { 0 } else { hits.first().location().page() - 1 }
      let pg = it.element.location().page() - off
      [#title-text(it.element.body)#it.fill#numbering("1", pg)]
    }
    outline(title: [目　錄])
  })
}
#pagebreak(to: "odd")

// ── 正文 ────────────────────────────────────────────────────────────────────
#{
  heng-setup({
    [#metadata(none) #front-end]
    for (i, id) in order.enumerate() {
      if i > 0 { pagebreak() }
      load-source(read("content/" + id + ".typ"), marks)
    }
  })
}
