// front.typ —— 封面与目錄（四种版式共用；内容的「样子」由各版式的书页模板决定）。
//
// 目录页码用 `metadata(<chapter>)` 定位：每章开头写一个 `<chapter>` 标签，目录里
// `query(<chapter>)` 按 id 取页码。页码减去前置页数（封面 + 目錄 = 2 页），
// 与正文的 `page-offset: 2` 一致。
#import "content/data.typ": chapters

/// 封面：书名 + 副题，竖排、距天 `lead`。
///
/// - `title` / `subtitle`：书名、副题。
/// - `lead`：书名距天头的空白。
/// - `title-size` / `sub-size`：字号（相对正文）。
#let cover(
  title: "四書章句集註",
  subtitle: "宋　朱熹　集注",
  lead: 55mm,
  title-size: 1.9em,
  sub-size: 1em,
  gap: 6em,
) = {
  // 竖排里「沿行方向的空白」用零高盒子给（行首 `h()` 会被吃掉）。
  box(width: lead, height: 0pt)
  text(size: title-size, title)
  box(width: gap, height: 0pt)
  text(size: sub-size, subtitle)
}

/// 章标记：目录用它定位页码。放在每章内容的最前面。
#let chapter-mark(id) = [#metadata((id: id)) <chapter>]

/// 目錄：一章一行（竖排里是沿列往下排），「章名……页码」。
///
/// - `transform`：文字变换。
/// - `numbering-style`：页码格式（`"1"` 阿拉伯 / `"一"` 汉字）。
/// - `offset`：前置页数（封面 + 目錄 = 2）。
/// - `sep`：章名与页码之间的引导符。
#let toc(
  transform: (s) => s,
  numbering-style: "1",
  offset: 2,
  sep: "……",
  head: "目　錄",
  head-size: 1.4em,
  line-gap: 2em,
) = context {
  let pages = (:)
  for e in query(<chapter>) {
    pages.insert(e.value.id, e.location().page())
  }
  let out = ()
  out.push(text(size: head-size, head))
  out.push(box(width: line-gap * 1.5, height: 0pt))
  for ch in chapters {
    let p = pages.at(ch.id, default: none)
    out.push(transform(ch.title))
    out.push(sep)
    out.push(if p == none { "?" } else { numbering(numbering-style, p - offset) })
    out.push(box(width: line-gap, height: 0pt))
  }
  out.join()
}
