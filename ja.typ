// 日式（JLReq / 竖排日式小说）风格：A5、右綴じ、每列 32 字 × 17 列、9.5–10.5pt、行送 1.8、
// 天地留白舒朗、无柱、ノンブル在ノド侧下端、章题另页（本列顶格、距天 2 字）、
// 日式标点（「、」「。」「」『』（）《》，黑色），集注作单行割注（〔〕小字、同列续排）。
//
// 编译：..\bin\typst-vertical.exe compile ja.typ out/ja.pdf --root .. --font-path ..\tategaki\bench\fonts
#import "../tategaki/presets/ja.typ": ja-book
#import "../tategaki/core.typ": title-inline
#import "common.typ": *
#import "front.typ": cover, toc, chapter-mark

// ── 版面 ────────────────────────────────────────────────────────────────────
// 9.5–10.5pt / 行送 1.7–1.8 / 每列 30–34 字 / 17 列（A5，天地留白舒朗）。
#let fs = 10pt
#let cpl = 45
#let nlines = 17
#let pitch = 1.71
#let note-size = 0.55em // 割注：正文の 0.55 倍（JLReq 3.4.2「本文の 1/2 程度」）
#let title-raise = 1em // 章題を天から下げる量（正文 1 字。段落の字下げと合わせて 2 字）
#let title-size = 1.4em // 大見出し：本文の 1.4 倍（JLReq 4.1.3：本文 10pt → 大見出し 14pt）

// ── 块渲染 ──────────────────────────────────────────────────────────────────
// `common` 的 `render-blocks` 只是把三个钩子的返回值 join 成一条行内流，所以：
//   - P / J / S：`parbreak()` **打头** → 各自成段（另起一列 + 缩进 1em）。
//     不能在块尾加 `parbreak()`，否则块尾的集注会被顶到下一列。
//   - Z：行内接排（单行割注、同列续排），块尾什么都不加，下一条经文打头的
//     `parbreak()` 才换列。
#let ja-text = s => parbreak() + punct-ja(s)
#let ja-zhi = s => parbreak() + punct-ja(s)
#let ja-note = s => note-line(punct-ja(s), size: note-size, bracket: ("〔", "〕"))

#let cfg = (
  text: ja-text,
  note: ja-note,
  zhi: ja-zhi,
)

// ── 一章的正文（章題 + 块流）────────────────────────────────────────────────
// 章題单独排、不另做扉页：`title-inline` 把每个字装进 1em 厚的盒子（列距不变），
// 直接排在流里，紧跟其后的集注仍在**同一列**继续，不会另起一列。
//
// 章題所在的列还要接下第一个正文块：否则 32 字的列里只有「章題 + 一小段注」，
// 上面空出一大块（用户说的「大块空白列」）。
//
// 这里没用 `common.render-blocks`：它按块顺序一对一调钩子，而本章开头要把「章題 →
// 紧跟的 Z → 第一个正文块」串成同一列（不给 parbreak），后面的块才按钩子走。钩子 `cfg`
// 仍然就是 `render-blocks` 的那三个，语义与共享层一致。
#let render-chapter(ch) = {
  let bs = ch.blocks
  let n = bs.len()
  let out = ()
  out.push(chapter-mark(ch.id))
  // 章題：距天 1 字 + 段落縮進 1 字 = 2 字，本列顶格。
  out.push(h(title-raise, weak: false))
  out.push(title-inline(ch.title, size: title-size))
  out.push(h(1em, weak: false)) // 題と本文の間
  let i = 0
  // ① 章題に直結する集注（每章第一个块是 Z 的情形）：同列续排。
  let had-note = false
  while i < n and bs.at(i).k == "Z" {
    out.push(ja-note(bs.at(i).t))
    had-note = true
    i += 1
  }
  // ② 第一个正文块也接在章題列里（否则章題列会空掉一大截）。
  if i < n {
    if had-note { out.push(h(1em, weak: false)) }
    out.push(punct-ja(bs.at(i).t))
    i += 1
  }
  // ③ 其余块：P / J / S 各自成段（另起一列、缩进 1em），Z 行内接排。
  while i < n {
    let b = bs.at(i)
    out.push(if b.k == "Z" { ja-note(b.t) } else if b.k == "H" { parbreak() + title-inline(punct-ja(b.t), size: 1.2em) + parbreak() } else { parbreak() + punct-ja(b.t) })
    i += 1
  }
  out.join()
}

// ── 封面 ──
#{
  show: ja-book.with(
    paper: "a5",
    font-size: fs,
    chars-per-line: cpl,
    lines: nlines,
    line-pitch: pitch,
    header: none,
    number: false,
    font: ("Harano Aji Mincho", "Noto Serif JP"),
  )
  cover()
}
#pagebreak()

// ── 目錄 ──
#{
  show: ja-book.with(
    paper: "a5",
    font-size: fs,
    chars-per-line: cpl,
    lines: nlines,
    line-pitch: pitch,
    header: none,
    number: true,
    number-side: "inner",
    page-offset: 2,
    font: ("Harano Aji Mincho", "Noto Serif JP"),
  )
  toc(transform: punct-ja, offset: 2)
}
#pagebreak()

// ── 正文 ────────────────────────────────────────────────────────────────────
#for (i, ch) in chapters.enumerate() {
  {
    show: ja-book.with(
      paper: "a5",
      font-size: fs,
      chars-per-line: cpl,
      lines: nlines,
      line-pitch: pitch,
      // 日式小说一般没有柱：不要书眉。
      header: none,
      // ノンブル在ノド侧下方（正文第 1 页 = 第 1 页）。
      number: true,
      number-side: "inner",
      page-offset: 2,
      font: ("Harano Aji Mincho", "Noto Serif JP"),
    )
    if i > 0 { pagebreak() }
    render-chapter(ch)
  }
}



