// 大陆横排本：GB/T 15834 标点、集注作脚注（按页重新编号）、引文整段缩进、正度 16 开。
//
// 横排**不是** tategaki 宏包的范围（宏包只做通用竖排），所以这一份自带版面设置；
// 只从宏包取与方向无关的通用件：标记件（引文缩进 / 专名号）、缺字矢量回退。
// 目录用 typst 默认的 `outline`（页码右对齐）；标题体里的注是脚注，内核会把它们从
// 目录条目与 PDF 书签里去掉，所以 `outline.entry` 上只需要改页码。
#import "../tategaki/lib.typ": *
#import "content/book.typ": order
#import "glyphs/registry.typ": glyph-registry

#let paper = (185mm, 260mm)
#let margin = (top: 22mm, bottom: 22mm, inside: 20mm, outside: 18mm)
#let fs = 10.5pt
#let fonts = ("Noto Serif SC", "Source Han Serif SC", "Noto Serif CJK SC", "SimSun", "Noto Serif CJK TC")

/// 源文档标记：`#zhu` / `#yin` / `#u` 的实现。
///
/// 注一律作**脚注**（按页重新编号），标题体里的注也一样：内核原生支持标题里的脚注，
/// 注落在页脚、目录条目与 PDF 书签里只留标题文字，所以不再需要 `as-note` /
/// `in-heading` 把标题里的注拆出来走行内小字。
#let marks = source-marks(
  note: (b) => footnote(text(size: 0.85em, b)),
  quote: (b) => quote-block(b, cells: 3),
  xian: (b) => xian-mark(b),
)

/// 标题规则（横排本）：卷题 / 序题（`= `）与篇题（`== `）各一套字号，标题后留 `after`。
///
/// 标题体不用再拆成「标题 + 注」（注是脚注，由内核排到页脚）：文字段按标题字号 / 字重排
/// （走 `title-inline`，行厚仍是正文字号），其余内容（脚注标记等）原样跟在后面。
#let heng-heading-rule(it, base: fs, size: 1.7em, sub-size: 1.2em, after: 0.6em) = {
  let d = it.at("depth", default: 1)
  let sz = if d <= 1 { size } else { sub-size }
  let kids = it.body.at("children", default: (it.body,))
  text(size: base, {
    for k in kids {
      if k.func() == text {
        title-inline(k.at("text", default: ""), size: sz, weight: "bold")
      } else {
        k
      }
    }
    box(width: after, height: 0pt)
  })
}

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
  // 缺字矢量回退：映射由实例的 `glyphs/registry.typ` 提供（宏包只给机制）。
  show: glyph-fallback.with(registry: glyph-registry)
  show heading: it => heng-heading-rule(it, base: fs, size: 1.7em, sub-size: 1.2em, after: 0.6em)
  body
}

// ── 封面 ────────────────────────────────────────────────────────────────────
#{ heng-setup(number: false, align(center, cover(lead: 0mm))) }

// ── 目录（typst 默认 outline：引导点 + 页码右对齐）────────────────────────────
#{
  heng-setup(number: false, {
    // 空白页要跟本书同尺寸：pagebreak 必须放在版式作用域里。
    pagebreak(to: "odd")
    // 目录条目：`it.body()` 里的脚注（源文件标题体里的 `#zhu` 注）已由内核去掉，
    // 这里只需要把页码改成与正文一致（从 1 起）。
    //
    // 条目走内核默认的 `it.indented(...)`：它返回**块**，所以每个条目独占一行，并
    // 按层级对齐。引导点与页码也照内核默认 `it.inner()` 的做法——`it.fill` 放进
    // `1fr` 宽的盒子撑满剩余空间，页码跟在后面、落在行尾。裸的 `it.fill`（repeat）
    // 会自己占满一整行，把页码挤到下一行行首。
    show outline.entry: it => context {
      let hits = query(<tategaki-front-end>)
      let off = if hits.len() == 0 { 0 } else { hits.first().location().page() - 1 }
      let pg = it.element.location().page() - off
      link(it.element.location(), it.indented(it.prefix(), {
        it.body()
        [ ]
        box(width: 1fr, it.fill)
        [ ]
        numbering("1", pg)
      }))
    }
    outline(title: [目　錄])
  })
}

// ── 正文 ────────────────────────────────────────────────────────────────────
#{
  heng-setup({
    pagebreak(to: "odd")
    [#metadata(none) #front-end]
    for (i, id) in order.enumerate() {
      if i > 0 { pagebreak() }
      load-source(read("content/" + id + ".typ"), marks)
    }
  })
}
