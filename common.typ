// 共享层：读 content/data.typ，把块序列交给三份样式渲染；三份的**文字**在这里统一。
//
// 内容模型（见 content/parse.sh）：
//   P = 序正文（大字）、J = 經文（大字）、S = 章旨（中字、另起一列）、Z = 集注（注文）。
//
// 三种体例只差「标点怎么处理」和「注怎么排」：
//   guji  朱笔句读（现代标点 → 零宽句读号）+ 双行夹注（本文件不排，见 guji.typ 的分列器）
//   tw    现代标点原样（CLReq / 教育部《重訂標點符號手冊》位置）+ 单行小注
//   ja    日式标点（，→、）+ 单行割注（〔〕）
//
// 这里的 `judou` / `punct-tw` / `punct-ja` 是**求值期**的纯文本变换，三份因此逐字同源。

#import "../tategaki/presets/guji.typ": guji-cell
#import "../tategaki/core.typ": inline-note-line
#import "content/data.typ": chapters

// 句读颜色（guji 用；tw / ja 不用朱色）
#let zhu-guji = rgb("#A6202A")

// 成对标点：句读体例里丢掉（传统句读不用引号 / 书名号 / 括号）
#let drop-chars = "「」『』《》〈〉（）【】〔〕〖〗｛｝“”‘’—…·﹏"

/// 句读：现代标点 → 零宽句读号。句（。？！）= 小圈、读（，、；：）= 小点；
/// 成对标点丢掉；其余字符原样。
///
/// - `color` / `size` / `stroke`：标记的颜色、外径、线粗。
/// - `dx` / `dy`：标记相对**上一字**的位置（转置空间：`dx` 沿行向下、`dy` 向页面左）。
#let judou(
  s,
  color: zhu-guji,
  size: 0.32em,
  stroke: 0.04em,
  dx: -0.15em,
  dy: 0.20em,
  drop: drop-chars,
) = {
  let out = ()
  let buf = ""
  for c in s.clusters() {
    if "。？！".contains(c) {
      if buf != "" { out.push(buf); buf = "" }
      out.push("\u{2060}") // 零宽禁断：标记不能和上一字断开
      out.push(guji-cell(
        width: 0pt,
        dx: dx - size / 2,
        dy: dy - size / 2,
        circle(radius: size / 2, stroke: stroke + color),
      ))
    } else if "，、；：".contains(c) {
      if buf != "" { out.push(buf); buf = "" }
      out.push("\u{2060}")
      out.push(guji-cell(
        width: 0pt,
        dx: dx - size / 2,
        dy: dy - size / 2,
        circle(radius: size * 0.34, fill: color),
      ))
    } else if drop.contains(c) {
      if buf != "" { out.push(buf); buf = "" }
    } else {
      buf += c
    }
  }
  if buf != "" { out.push(buf) }
  if out.len() == 0 { [] } else { out.join() }
}

// ───────────────────────── 现代标点体例 ─────────────────────────

/// 台湾 / 点校本：标点**原样保留**（成对标点也保留），位置交给字体的竖排字形与
/// `tw-book(punct:)` 的位移表。
#let punct-tw(s) = s

/// 日式：逗号改「、」（JLReq：読点用「、」），其余标点原样（「」『』。？！：（）《》）。
#let punct-ja(s) = s.replace("，", "、")

/// 注文的单行小注（tw / ja 共用）：`inline-note-line` 的薄封装，只负责把注文转换好。
///
/// - `s`：注文（已过标点体例）。
/// - `size`：注文字号。
/// - `bracket`：括弧（ja 用 `("〔", "〕")`，tw 用 `none`）。
#let note-line(s, size: 0.7em, bracket: none) = inline-note-line(s, size: size, bracket: bracket)

// ───────────────────────── 块渲染 ─────────────────────────

/// 把一章的块渲染成内容。`cfg` 是样式给的三个钩子：
///
/// - `text(s)`：正文（P / J）→ 行内内容。
/// - `note(s)`：集注（Z）→ 行内内容（`guji` 自己实现分列器，不用本函数）。
/// - `zhi(s)`：章旨（S）→ 整段内容（含换行 / 缩进）。
///
/// 钩子拿到的都是**原始字符串**，标点体例由钩子自己决定（保证三份文字同源）。
#let render-blocks(ch, cfg) = {
  let out = ()
  for b in ch.blocks {
    if b.k == "Z" {
      out.push((cfg.note)(b.t))
    } else if b.k == "S" {
      out.push((cfg.zhi)(b.t))
    } else if b.k == "H" {
      // 篇题（學而第一 / 梁惠王章句上）
      out.push((cfg.at("h", default: cfg.text))(b.t))
    } else if b.k == "T" {
      // 章题（章旨后紧跟的短句「釋明明德。」）
      out.push((cfg.at("ti", default: cfg.text))(b.t))
    } else {
      out.push((cfg.text)(b.t))
    }
  }
  out.join()
}
