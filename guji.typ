// 古籍（四庫）风格：140×190mm 半叶、四周双边、白口、单鱼尾、乌丝栏、每列 20 字 × 10 列、
// 朱笔句读、双行夹注、封面题签 + 藏书印、卷末牌记。
//
// 编译：build.sh（或 typst-vertical compile guji.typ out/guji.pdf --root ..）
//
// **分列器**：古籍是严格的字格版面（每列 20 格、每字 1 格），但夹注是半角小字
// （1 行 = 2 字 = 0.5 格）。长夹注要「排满本列再换列」，就必须知道本列已经用掉几格。
// 这里在**生成内容时**自己记账（不靠 `here()` introspection，那个在长文档里不收敛）：
// 正文每字 +1 格、标题每字 +1.3 格、夹注按段 +⌈字数/2⌉/2 格、章旨另起一列后清零。
// 记账与 `guji-jiazhu-xu` 的切段用同一套格子数，所以段界正好落在列底。
#import "../tategaki/presets/guji.typ": *
#import "common.typ": *
#import "front.typ": cover, toc, chapter-mark

#let per-line = 25 // 与下面 guji-book 的 chars-per-line 一致
#let zhu = rgb("#A6202A")
#let jd = (color: zhu, size: 0.34em, dx: -0.15em, dy: 0.20em)

#let jd-text(s) = judou(s, color: jd.color, size: jd.size, dx: jd.dx, dy: jd.dy)

#let chapter-content(ch) = {
  // 本列已用格数（可以是半格）。0 = 列首。
  let used = 0.0
  let out = ()
  // 卷端题名：行内排（列距不变）；后面紧跟的是注，就接在同一列，否则另起一列。
  out.push(chapter-mark(ch.id))
  out.push(guji-heading(ch.title, size: 1.3em))
  used = 1.3 * ch.title.clusters().len()
  let first = ch.blocks.at(0, default: none)
  if first == none or first.k != "Z" {
    out.push(linebreak())
    used = 0
  }
  for (bi, b) in ch.blocks.enumerate() {
    let nk = if bi + 1 < ch.blocks.len() { ch.blocks.at(bi + 1).k } else { "" }
    if b.k == "Z" {
      let c = jd-text(b.t)
      let n = guji-atoms(c).len()
      // 本列只剩不到 1 格时，塞一段「1 格」的注反而会被挤到下一列、把本列尾巴空掉，
      // 不如堂堂正正提前换列（刻本也是这么做的：夹注放不下就从下一列列首起）。
      if per-line - used < 1 {
        out.push(linebreak())
        used = 0
      }
      let avail = calc.max(1, int(calc.floor(per-line - used)))
      out.push(guji-jiazhu-xu(
        c,
        cells: per-line,
        first-cells: avail,
        size: 0.5em,
        bracket: false,
      ))
      // 与 guji-jiazhu-xu 相同的切法：第一段最多 4×avail 个原子，之后每段 4×per-line 个。
      let cap1 = 4 * avail
      if n <= cap1 {
        used = used + calc.ceil(n / 2) / 2
        if used >= per-line { used = 0 }
      } else {
        let rest = n - cap1
        let full = 4 * per-line
        while rest > full { rest = rest - full }
        used = calc.ceil(rest / 2) / 2
        if used >= per-line { used = 0 }
      }
    } else if b.k == "S" {
      // 章旨：另起一列、低 2 格、中字。
      // 中字走 `guji-text`：列厚仍是 1 格、字形在列内居中——直接 `text(size: 0.85em)`
      // 会把那一列撑瘦 0.15em，后面所有列跟着左移、和界行对不上。
      out.push(linebreak())
      out.push(guji-taitou(kind: "space", n: 2))
      let c = jd-text(b.t)
      out.push(guji-text(c, size: 0.85em))
      used = calc.rem(2 + 0.85 * guji-atoms(c).len(), per-line)
      // 章题（T）紧跟章旨时排在同一列，不换列。
      if nk != "T" {
        out.push(linebreak())
        used = 0
      }
    } else if b.k == "H" {
      // 篇题（學而第一 / 梁惠王章句上）：另起一列、低 3 格、1.15em
      out.push(linebreak())
      out.push(guji-taitou(kind: "space", n: 3))
      out.push(guji-text(jd-text(b.t), size: 1.15em))
      out.push(linebreak())
      used = 0
    } else if b.k == "T" {
      // 章题：接在章旨后面、不缩进（「右傳之首章。釋明明德。」）
      let c = jd-text(b.t)
      out.push(c)
      used = calc.rem(used + guji-atoms(c).len(), per-line)
    } else {
      // P（序）/ J（經文）：大字，连续排
      let c = jd-text(b.t)
      out.push(c)
      used = calc.rem(used + guji-atoms(c).len(), per-line)
      if used < 0.01 { used = 0 }
    }
  }
  out.join()
}

// ── 封面：题签 + 白文藏书印 ──────────────────────────────────────────────────
#{
  show: guji-book.with(
    paper: (140mm, 190mm),
    font-size: 18pt,
    chars-per-line: per-line,
    lines: 10,
    line-pitch: 1.6,
    font: guji-fonts,
    frame: none,
    banxin: false,
    rules: false,
    punctuation: "modern",
    paper-color: white,
  )
  (
    guji-tiqian[四書章句集註],
    guji-seal-at("朱熹之印", kind: "baiwen", cols: 2, size: 2.4cm, x: 22mm, y: 118mm),
  ).join()
  pagebreak()
}

// ── 目錄 ────────────────────────────────────────────────────────────────────
#{
  show: guji-book.with(
    paper: (140mm, 190mm),
    font-size: 18pt,
    chars-per-line: per-line,
    lines: 10,
    line-pitch: 1.64,
    font: guji-fonts,
    title: [四書章句集註],
    juan: 1,
    frame: "double",
    banxin: "baikou",
    yuwei: "single",
    jiehang: "wu",
    punctuation: "modern",
    paper-color: white,
    page-offset: 2,
    line-probe: false,
  )
  toc(numbering-style: "一", offset: 2)
}
#pagebreak()

// 正文页码从「一」起（封面 + 目錄不计入正文页码）
#let page-offset = 2

// ── 四篇：每篇一个 guji-book 作用域（版心题名 / 卷次各自独立，页码连续）───────────
#for (i, ch) in chapters.enumerate() {
  {
    show: guji-book.with(
      paper: (140mm, 190mm),
      font-size: 18pt,
      chars-per-line: per-line,
      lines: 10,
      line-pitch: 1.64,
      font: guji-fonts,
      title: [四書章句集註],
      juan: if i < 2 { 1 } else { 2 },
      frame: "double",
      banxin: "baikou",
      yuwei: "single",
      jiehang: "wu",
      punctuation: "modern",
      paper-color: white,
      line-probe: false,
      page-offset: page-offset,
    )
    chapter-content(ch)
  }
}

// ── 卷末：牌记 ──────────────────────────────────────────────────────────────
#{
  show: guji-book.with(
    paper: (140mm, 190mm),
    font-size: 18pt,
    chars-per-line: per-line,
    lines: 10,
    line-pitch: 1.6,
    font: guji-fonts,
    title: [四書章句集註],
    juan: 2,
    frame: "double",
    banxin: "baikou",
    yuwei: "single",
    jiehang: "wu",
    punctuation: "modern",
    paper-color: white,
    line-probe: false,
    page-offset: page-offset,
  )
  pagebreak()
  guji-paiji("四書章句集註　大學中庸", cols: 2, size: 0.8em, double: true)
}
