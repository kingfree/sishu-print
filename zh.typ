// 中华书局式繁体竖排（「新編諸子集成」版式）：大 32 开、双行小字夹注、章旨低 2 格、
// 章题接章旨、书眉/页码在版心外、无版框界行。
//
// 版面比例取自《四書章句集注》（中华书局）扫描本：11pt / 行送 1.56 / 每列 44 字 × 17 列，
// 注 0.5em 双行。段落与文本类型也按该书划分：
//
//   P 序正文      —— 大字，段首低 2 格
//   J 經文        —— 大字，连排（不缩进）
//   T 章题        —— 大字，接在章旨后、不缩进（「右傳之首章。釋明明德。」）
//   S 章旨        —— 大字，另起一列、低 2 格
//   Z 集注        —— 0.5em 双行小字，右小列读到底再读左小列；按本列剩余格数切段
//   章题（書名下的篇名，如「大學章句」）—— 1.35em，紧跟的注 / 正文接在同一列
#import "../tategaki/presets/zh.typ": zh-book, zh-heading, zh-note, zh-note-xu, zh-indent
#import "../tategaki/presets/guji.typ": guji-atoms
#import "common.typ": *
#import "front.typ": cover, toc, chapter-mark

#let per-line = 41 // 与 zh-book 的 chars-per-line 一致

// 中华书局：点号用大陆直排位置（字面右上），标点原样保留。
#let txt(s) = punct-tw(s)

#let chapter-content(ch) = {
  // 本列已用格数（可为半格）：正文每字 1 格、章题 1.35 格、注每段 ⌈字数/2⌉/2 格。
  let used = 0.0
  let out = ()
  out.push(chapter-mark(ch.id))
  out.push(zh-heading(ch.title))
  used = 1.35 * ch.title.clusters().len()
  let blocks = ch.blocks
  let n = blocks.len()
  for (i, b) in blocks.enumerate() {
    let nk = if i + 1 < n { blocks.at(i + 1).k } else { "" }
    if b.k == "Z" {
      let c = txt(b.t)
      let atoms = guji-atoms(c).len()
      if per-line - used < 1 {
        out.push(linebreak())
        used = 0
      }
      let avail = calc.max(1, int(calc.floor(per-line - used)))
      out.push(zh-note-xu(c, cells: per-line, first-cells: avail))
      let cap1 = 4 * avail
      if atoms <= cap1 {
        used = used + calc.ceil(atoms / 2) / 2
        if used >= per-line { used = 0 }
      } else {
        let rest = atoms - cap1
        let full = 4 * per-line
        while rest > full { rest = rest - full }
        used = calc.ceil(rest / 2) / 2
        if used >= per-line { used = 0 }
      }
    } else if b.k == "S" {
      // 章旨：另起一列、低 2 格；紧跟章题时不换列。
      out.push(linebreak())
      out.push(zh-indent(2))
      let c = txt(b.t)
      out.push(c)
      used = calc.rem(2 + guji-atoms(c).len(), per-line)
      if nk != "T" {
        out.push(linebreak())
        used = 0
      }
    } else if b.k == "H" {
      // 篇题（學而第一 / 梁惠王章句上）：另起一列、低 3 格、1.2em
      out.push(linebreak())
      out.push(zh-indent(3))
      out.push(zh-heading(b.t, size: 1.2em))
      out.push(linebreak())
      used = 0
    } else if b.k == "T" {
      // 章题：接在章旨后面，不缩进、不换列。
      let c = txt(b.t)
      out.push(c)
      used = calc.rem(used + guji-atoms(c).len(), per-line)
    } else if b.k == "P" {
      // 序：段首低 2 格。
      let c = txt(b.t)
      out.push(zh-indent(2))
      out.push(c)
      used = calc.rem(used + 2 + guji-atoms(c).len(), per-line)
    } else {
      let c = txt(b.t)
      out.push(c)
      used = calc.rem(used + guji-atoms(c).len(), per-line)
    }
  }
  out.join()
}

// ── 封面 ──
#{
  show: zh-book.with(
    paper: "d32",
    font-size: 11pt,
    chars-per-line: per-line,
    lines: 17,
    line-pitch: 1.55,
    title: [四書章句集註],
    header-odd: none,
    header-even: none,
    number: false,
  )
  cover()
}
#pagebreak()

// ── 目錄 ──
#{
  show: zh-book.with(
    paper: "d32",
    font-size: 11pt,
    chars-per-line: per-line,
    lines: 17,
    line-pitch: 1.55,
    title: [四書章句集註],
    header-odd: [四書章句集註],
    header-even: [四書章句集註],
    number: true,
    numbering: "一",
    page-offset: 2,
  )
  toc(numbering-style: "一", transform: txt, offset: 2)
}
#pagebreak()

// ── 正文 ────────────────────────────────────────────────────────────────────
#for (i, ch) in chapters.enumerate() {
  {
    show: zh-book.with(
      paper: "d32",
      font-size: 11pt,
      chars-per-line: per-line,
      lines: 17,
      line-pitch: 1.55,
      title: [四書章句集注],
      header-odd: ch.title,
      header-even: [四書章句集注],
    )
    if i > 0 { pagebreak() }
    chapter-content(ch)
  }
}
