# 四書章句集注 · 四种竖排版式 + 横排本

用 [tategaki](../tategaki) 的 **guji / zh / tw / ja** 四个竖排预设加一个 **heng** 横排预设，
把《四書章句集注》全文排成五份 PDF（古籍、中华书局式、港台 CLReq、日式 JLReq、大陆横排）。

| 文件 | 开本 | 体例 |
|---|---|---|
| `out/guji.pdf` | 140 × 190 mm 半叶，右綴じ | 四庫本：版框界行、朱笔句读、双行夹注 |
| `out/zh.pdf` | 140 × 203 mm（大 32 开），右綴じ | 中华书局式：半角标点、单行小注 |
| `out/tw.pdf` | A5（148 × 210 mm），右綴じ | 台湾 CLReq：真标点、单行小注、仿宋标题 |
| `out/ja.pdf` | A5（148 × 210 mm），右綴じ | 日式 JLReq：割注（无括号）、黑体标题 |
| `out/heng.pdf` | 正度 16 开 185 × 260 mm，横排 | 大陆横排：GB/T 15834、集注作脚注 |

## 数据源：直接求值，没有中间产物

`content/<章id>.typ`（33 个文件，**手工维护**）是唯一数据源，格式就是 typst 标记：

```typst
= 卷题#zhu[卷题的注]          == 篇题#zhu[篇题的注]
段落（一章一段，集注内联 #zhu[…]）
#yin[ 段落 ]                  引文单元（整段缩进）
#u[人名]                      专名号（行内）
#linebreak()                  显式断行
```

**换行约定**：空行（两个回车）= 分段；单个回车紧跟字符只是为了看着舒服，**不产生任何断行**；
只有显式 `#linebreak()` 才断。

五份版式各自 `load-source(read("content/<id>.typ"), <预设>-marks())` 把源文件**求值成内容**，
`#zhu` / `#yin` / `#u` 由预设提供实现。**没有块模型、没有中间产物、没有内容构建脚本**
（`build.sh` 只负责编译 PDF）—— 源文件改了直接重编即可。章顺序在 `content/book.typ`。

## 规则都在宏包里

实例（`zh.typ` / `tw.typ` / `ja.typ` / `guji.typ` / `heng.typ`）只给参数，正文之外几乎没有代码：
标题规则、目录、专名号 / 书名号 / 圈号、句读九宫定位、引文缩进、注的排法、缺字矢量回退
全部在 [tategaki](../tategaki) 的 `core.typ` / `marks.typ` / `toc.typ` / `source.typ` 与各预设里。

## 依赖

```bash
# 1) 竖排宏包
git clone https://github.com/kingfree/tategaki ../tategaki
# 2) 带竖排补丁的 typst（feat/vertical-min 分支），编出 typst.exe 放到 ../bin/typst-vertical.exe
git clone https://github.com/kingfree/typst ../typst-vertical
```

字体放 `../tategaki/bench/fonts` 与本机 `../fonts-local`；横排本用系统的 Noto Serif SC，
台湾标题用系统的 FangSong，日文标题用 MS Gothic。

## 编译与自检

```bash
./build.sh          # 五份 PDF + preview/ 前 3 页 PNG
./check.sh          # 页数 / 页面尺寸 / 字体嵌入 / 缺字（字符多重集比对）
```

- 内核**必须**用带竖排补丁的 typst（`../bin/typst-vertical.exe`）；`BIN=/path/to/typst ./build.sh` 可覆盖。
- 排版库用相对路径 `../tategaki/...`，编译时 `--root ..`。
- `check.sh` 需要 poppler（`pdfinfo` / `pdftotext` / `pdffonts`）。

## 五种版式的差异

| | guji | zh | tw | ja | heng |
|---|---|---|---|---|---|
| 方向 | 竖排右綴じ | 竖排右綴じ | 竖排右綴じ | 竖排右綴じ | 横排 |
| 标点 | 朱笔句读（九宫定位） | 半角（`punct-adjust: "half"`） | 台湾标准（点号居中） | 日式（`，`→`、`） | GB/T 15834 |
| 注 | 双行夹注 0.5em、居中 | 单行小注 0.75em | 单行小注 | 割注 0.7em、无括号 | 页脚脚注（按页编号） |
| `#yin` | 引文整段低 3 格 | 引文整段低 3 格 | 引文整段低 3 格 | 引文整段低 3 格 | 引文整段右缩进 3 格 |
| 书名号 | 《》→ 波浪线（朱） | 《》→ 波浪线 | 保留《》 | 保留《》 | 保留《》 |
| 标题 | 刻本（字格整数倍） | 粗体宋体 | 仿宋 | 黑体 | 粗体宋体 |
| 目录 | 上下两栏 | 上下两栏 | 上下两栏 | 上下两栏（目次） | 每条一行 |

## 已知问题

1. **竖排 PDF 的文字抽取顺序不可靠**，所以 `check.sh` 用**字符多重集**比对（缺字必须为 0）。
2. **专名号只渲染源文件里标了 `#u[…]` 的**；没有自动识别（人名要靠校对）。
3. 源文里个别私用区异体字在字体里没有，靠**实例自带**的矢量回退（`glyphs/`）补字形：
   字符 → SVG 的映射由本实例登记（`glyphs/registry.typ`），宏包只提供 `glyph-fallback` 机制，
   不携带字形数据；没登记的缺字照旧显示字体的 `.notdef`（☒ 框）。

## 文件

```
sishu-print/
├── build.sh  check.sh
├── guji.typ  zh.typ  tw.typ  ja.typ  heng.typ     五份实例（只给参数）
├── content/
│   ├── book.typ       全书章顺序
│   └── <章id>.typ     33 个手工维护的数据源
├── glyphs/            缺字矢量字形：33 个 SVG（`U+EEB9.svg` 这样的码位名）+ registry.typ
└── out/               五份 PDF
```

## 许可

- 代码（`.typ` / `.sh`）：MIT。
- 文本：朱熹《四書章句集注》为公有领域；**句读 / 标点与底本**参照中华书局《四書章句集注》
  （新編諸子集成）整理，仅供学习研究，请勿商用。
