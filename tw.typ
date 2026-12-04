// 港台（CLReq / 教育部《重訂標點符號手冊》）风格：A5、右綴じ、
// **真标点**（。，、；：？！「」『』（）《》，黑色，直排点号居中）、
// **单行小注**（中华书局点校本样式：注文小一号、同一列续排、不加括号、不用双行夹注）、
// 无框线、无朱色，柱在外侧、ノンブル在ノド侧。
//
// ── 这套竖排内核的两个硬约束（实测）────────────────────────────────────────
//
// 1. **「段」按整列切**：`parbreak()` / `linebreak()` 都是**换列**（竖排里「行」就是列）。
//    所以章题不能做成「占满整列的 heading 块」，注也不能 `parbreak()` 另起一段——
//    那会把一整列空掉（剩 20 多格空白），正是要修的「大块空白列」。
//    做法：每章**一整段**，所有块用行内方式接排，空行 / 缩进用 `box(width: n*1em,
//    height: 0pt)`（不可裁的行内空白）来给，注自然在列内续排。
// 2. **行首的 `h()` 会被吃掉**（流首尤其明显），给空白必须用零高盒子，不能用 `h()`。
//
// 编译：..\bin\typst-vertical.exe compile tw.typ out/tw.pdf --root .. --font-path ..\tategaki\bench\fonts --font-path ..\fonts-local
#import "../tategaki/presets/tw.typ": tw-book
#import "../tategaki/core.typ": title-inline
#import "common.typ": *
#import "front.typ": cover, toc, chapter-mark

// 列内空白（n 格）：零高盒子，不会像行首 `h()` 那样被裁掉，也不会撑厚列。
#let gap(n) = box(width: n * 1em, height: 0pt)

// ───────────────────────── 单行小注 ─────────────────────────
//
// `core.typ` 的 `inline-note-line` 是**逐字**装盒子，盒子与盒子之间处处可断，于是「行首
// 禁则」在盒子边界失效：实测整份 801 列里有 86 列以孤立的「，/。」开头（列首孤点）。
// 这里把「收尾标点」并进**前一个字的盒子**（仍是一格厚、总前进量不变），标点就不会
// 被断到下一列；「起首标点」同理并进后一个字。
#let noclose = "。，、；：？！）」』》〉〕】｝·…—"
#let noopen = "「『《〈（〔【｛"

// 一格盒子里放 1–2 个小字；`width` 是沿行前进量（`n × size`），`height` 固定 1em，
// 所以小注不会把列撑薄、列距与正文一致。
//
// `place` 的 `dy` 在竖排里是**块向**（页面左右），与字数无关：`(1em - size) / 2` 让小字
// 居到列轴上。写成 `(thick - size * n) / 2` 会把双字盒整体横向挪偏（实测偏 0.34em）。
#let note-cell(chars, size) = context {
  let thick = text.size
  let cs = chars.clusters()
  let w = cs.map(c => measure(text(size: size, c)).width).fold(0pt, (a, b) => a + b)
  box(
    width: w,
    height: thick,
    baseline: 50%,
    place(top + left, dx: 0pt, dy: (thick - size) / 2, text(size: size, chars)),
  )
}

/// 单行小注（注文小一号、同一列续排、不加括号）。
#let single-note(s, size: 0.7em) = {
  let out = ()
  let buf = ""
  let pending = false
  for c in s.clusters() {
    if pending {
      buf += c
      pending = false
    } else if noclose.contains(c) and buf != "" {
      buf += c
    } else {
      if buf != "" { out.push(note-cell(buf, size)) }
      buf = c
      if noopen.contains(c) { pending = true }
    }
  }
  if buf != "" { out.push(note-cell(buf, size)) }
  out.join()
}

// ───────────────────────── 章题 ─────────────────────────
//
// 章题直接排在章首那一列里：头顶空 3 格（靠上但不顶格），下面接注 / 正文。
// 章题**不占满整列**——后面紧跟的集注（如「大學章句」后的「大，舊音泰…」）就在同一列
// 继续往下排，不另起一列。
//
// `after` 要与「下一块自己的段首缩进」配平，避免章题后面空出两种不同的距离：
// 章首是注（Z）时注不加缩进，这里留 1 格；章首是正文 / 章旨时下一块自带 2 格缩进。
//
// `title-inline` 逐字装进 1em 厚的盒子里，字形向行间溢出、**列距不变**；直接用
// `text(size: 1.4em, …)` 会把那一列撑厚、整页列位偏移。
#let chapter-title(body, before: 3, after: 1, size: 1.4em) = {
  gap(before)
  title-inline(body, size: size)
  gap(after)
}

// ───────────────────────── 块钩子 ─────────────────────────
//
// 三个钩子只负责「文字 → 行内内容」，段首缩进（两格）也放在钩子里：注（Z）同一列里
// 以小字续排、不缩进，正文 / 章旨各成一段、缩进两格。
#let cfg = (
  // 正文（P / J）：真标点原样 + 段首缩进两格。
  text: (s) => gap(2) + punct-tw(s),
  // 章旨（S）：同上，普通缩进段落（不另起一列、不另换字号）。
  zhi: (s) => gap(2) + punct-tw(s),
  // 集注（Z）：单行小注，0.7em，同一列续排，不加括号、不缩进。
  // 逐字装 1em 厚的盒子（标点并入前字），所以小字不会把列撑薄、列距不变，
  // 标点也不会被断到列首。
  note: (s) => single-note(punct-tw(s), size: 0.7em),
  // 篇题（學而第一）：另起一段、低 3 格、1.2em
  h: (s) => gap(3) + title-inline(punct-tw(s), size: 1.2em) + gap(1),
)

// ── 封面 ──
#{
  show: tw-book.with(
    paper: "a5",
    font-size: 10.5pt,
    chars-per-line: 43,
    lines: 16,
    line-pitch: 1.73,
    title: [四書章句集註],
    header: none,
    footer: none,
    font: ("Noto Serif CJK TC",),
    punct: "noto",
    punct-style: "centered",
    tcy: true,
  )
  cover()
}
#pagebreak()

// ── 目錄 ──
#{
  show: tw-book.with(
    paper: "a5",
    font-size: 10.5pt,
    chars-per-line: 43,
    lines: 16,
    line-pitch: 1.73,
    title: [四書章句集註],
    header: [四書章句集註],
    footer: none,
    font: ("Noto Serif CJK TC",),
    punct: "noto",
    punct-style: "centered",
    tcy: true,
    page-offset: 2,
  )
  toc(transform: punct-tw, offset: 2)
}
#pagebreak()

#for (i, ch) in chapters.enumerate() {
  {
    show: tw-book.with(
      paper: "a5",
      font-size: 10.5pt,
      chars-per-line: 43,
      lines: 16,
      line-pitch: 1.73,
      title: [四書章句集註],
      header: [四書章句集註　#ch.title],
      footer: auto,
      header-side: "outer",
      number-side: "inner",
      font: ("Noto Serif CJK TC",),
      // 台湾标准标点：真正的标点字符 + 直排点号居中（CLReq 2.1.2）。
      punct: "noto",
      punct-style: "centered",
      tcy: true,
      page-offset: 2,
    )
    if i > 0 { pagebreak() }
    // 章首第一块是注时，章题后只留 1 格（注紧随章题）；否则交给正文自己的段首缩进。
    let first-is-note = ch.blocks.len() > 0 and ch.blocks.at(0).k == "Z"
    chapter-mark(ch.id)
    chapter-title(ch.title, after: if first-is-note { 1 } else { 0 })
    render-blocks(ch, cfg)
  }
}
