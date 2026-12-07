# Layout & fonts: matching the original

The user asked for the translation to *look like the original*: the same font family, the same
page frame, and headings, figures and tables in the same places. Eyeballing an 80-dpi render is
not enough. In the LightRAG translation, the text block was 19pt too high, the line spacing was
12pt instead of 11pt, and the arXiv stamp was 70pt off, and every visual check passed anyway.
**Measure, then compare numbers.**

## Contents
1. Fonts
2. Measuring the page frame
3. Conference presets (starting points)
4. Page 1: title block, stamp
5. Floats, tables, figures
6. LaTeX gotchas we already hit
7. Environment (this Mac)

---

## 1. Fonts

`scripts/pdftool info orig.pdf` lists the embedded fonts and suggests a replacement for each.
Use the same design. If the original font has no Vietnamese glyphs, use its extended clone:

| Original (BaseFont)                         | Use (OpenType, load by file name)                 |
|---------------------------------------------|---------------------------------------------------|
| NimbusRomNo9L-*, Times-*, NimbusRoman       | `texgyretermes` (TeX Gyre Termes = extended Nimbus Roman, same shapes) |
| NimbusSan*, Helvetica, Arial                | `texgyreheros`                                    |
| Palatino, URWPalladio                       | `texgyrepagella`                                  |
| Bookman / Century Schoolbook                | `texgyrebonum` / `texgyreschola`                  |
| NimbusMono, Courier                         | `texgyrecursor`                                   |
| Inconsolatazi4                              | `Inconsolatazi4` (files `Inconsolatazi4-Regular.otf`, `-Bold.otf`) |
| CMR/CMBX/CMTI, LMRoman (default LaTeX text) | `lmroman10` (Latin Modern; tested: full Vietnamese) |
| CMTT / CMSS                                 | `lmmono10` / `lmsans10`                           |
| CMMI, CMSY, CMEX, MSBM (math)               | keep: `\usepackage[no-math]{fontspec}` leaves math in CM |
| NewTXMI / txmia / TeXGyreTermesX (Times math) | `\usepackage{newtxmath}` after fontspec[no-math] |
| Fonts only inside Form XObjects (Calibri…)  | they live inside figures, and figures are cropped, so ignore them |

```latex
\usepackage[no-math]{fontspec}
\setmainfont{texgyretermes}[Extension=.otf, UprightFont=*-regular, BoldFont=*-bold,
  ItalicFont=*-italic, BoldItalicFont=*-bolditalic]
\setmonofont{Inconsolatazi4}[Extension=.otf, UprightFont=*-Regular, BoldFont=*-Bold]
% Latin Modern: \setmainfont{lmroman10}[Extension=.otf, UprightFont=*-regular, BoldFont=*-bold,
%   ItalicFont=*-italic, BoldItalicFont=*-bolditalic]
```

- **Load by file name with `Extension=.otf`.** On macOS, XeTeX cannot find fonts that live in texmf by
  their font name. Check that a file exists with `kpsewhich texgyretermes-regular.otf`.
- Check glyph coverage: `scripts/build.sh` reports every `Missing character`. The count must be 0.
- Known difference that cannot be fixed cleanly: TeX Gyre Termes has real small caps, while the
  `times` package used by ICLR/NeurIPS fakes them. Small-caps titles and headings therefore come out
  ~10% narrower. Accept it and don't hack around it.
- Measure the monospace size: compare the width of a URL with `pdftool find`. In LightRAG the URL was
  identical at 10pt, but the email line was `\small` (90% width).

## 2. Measuring the page frame

```bash
scripts/pdftool frame orig.pdf 2      # a plain text page, not page 1
scripts/pdftool frame vi.pdf 2        # after building — the numbers should match within ~1pt
```
The output lists dark bands in pt from the top, the left margin and the text width. How to read it:

- **Header rule**: the thin band near the top. In ICLR it is at y≈39.
- **Text block top** ≈ (first text band top) − ~3pt. A 10pt Times glyph top sits ~3pt below the
  block top when `\topskip`=10pt. Example, ICLR: first band 85 → `top=82pt`.
- **headsep** ≈ text top − rule y (ICLR: 82 − 39.5 = 42.5pt).
- **Line pitch** = distance between consecutive band tops inside a paragraph. ICLR/NeurIPS use 11pt.
  The default `article` 10pt uses 12pt, so redefine the size commands (§3).
- **footskip** ≈ page-number band bottom − (top + textheight). In ICLR: 759 − (82 + 648) ≈ 29pt.
- **Left margin / text width**: read them from the "text-like lines" summary (ICLR: 108pt = 1.5in, 5.5in).
- Two-column papers: use `pdftool find` on a word at the start of a right-column line. The column gap
  = x0(right) − (left + column width).

Then run `python3 scripts/verify.py layout orig.pdf vi.pdf vi.tex` to see the page and y-drift of
every heading and Figure/Table caption. Drift that grows slowly through a long section is normal,
because Vietnamese runs longer than English. A **constant offset from the first pages** means a
frame or font-size bug: fix it.

## 3. Conference presets (starting points; always confirm with `frame`)

| Style | Paper / cols | Text block | Body size | Headings |
|---|---|---|---|---|
| **ICLR** (measured) | letter, 1 col | 5.5in × 9in, left 1.5in, top 82pt, headsep 42.5pt, footskip 29pt, header rule | 10/11pt Times | small caps: section `\large`, subsection `\normalsize` |
| **NeurIPS** | letter, 1 col | 5.5in × 9in, left 1.5in; no header rule | 10/11pt Times | bold; title centered `\LARGE` bold between a 4pt and a 1pt rule |
| **ICML** | letter, 2 col | 6.75in × 9in, columnsep 0.25in; running-title header | 10pt Times | bold, section `\large` |
| **ACL / EMNLP / NAACL** | A4, 2 col | margins 2.5cm, columnsep 0.6cm | 11pt Times | bold; title `\Large` bold centered; parindent ≈1em |
| **CVPR / ICCV** | letter, 2 col | 6.875in × 8.875in, columnsep 0.3125in | 10pt Times | bold, numbered "1. Introduction" |
| **IEEEtran (conf)** | letter/A4, 2 col | ~7.16in wide | 10pt Times | centered small caps "I. INTRODUCTION"; subsection italic "A."; captions "Fig. 1." / "TABLE I" |
| **LNCS** | A4, 1 col | 12.2cm × 19.3cm | 10pt CM/Times | bold, run-in `\paragraph` |
| **plain article (arXiv)** | letter/A4, 1 col | wide margins (~345pt text at 10pt) | CM → Latin Modern | `\Large`/`\large` bold |

The size block for ICLR/NeurIPS (already in `assets/template.tex`): `\normalsize` 10/11,
`\small` 9/10, `\footnotesize` 9/10, `\scriptsize` 7/8, `\large` 12/14, `\Large` 14.4/16. With
article's default 10/12 the LightRAG translation came out 22 pages instead of 20, and every
page after page 2 drifted.

Two-column papers use `\documentclass[...,twocolumn]{article}`, put the title block inside
`\twocolumn[{...}]`, and use `figure*`/`table*` for full-width floats. `STAIR_vi/STAIR_vi.tex` is an
earlier example.

## 4. Page 1: title block and arXiv stamp

- Compare positions with
  `pdftool compare orig.pdf vi.pdf "<title line 1>" "<first author>" "<an email>" "Abstract" "1 Introduction"`
  and tune the `\vspace` values until every item is within ~1pt. The values in the template are
  already tuned for ICLR.
- The title block starts with `\vspace*{…}`. A negative value is normal, because `\topskip` and
  `\parskip` push the first line down.
- **arXiv stamp**: run `pdftool find orig.pdf "arXiv:2410.05779v3"` → `x 17.0-37.0 ytop 393.9-560.0`,
  which gives `\put(18.9pt,-560pt)` (x0 + ~2pt, minus the bottom y). Use `\fontsize{20}{20}`, gray 0.5,
  `\rotatebox{90}`, inside `\AddToHookNext{shipout/background}`. Verify with `find` on the output.
- Footnotes on the title page (corresponding author, equal contribution): translate the text and
  keep the symbol (`\fnsymbol`).

## 5. Floats, tables, figures

- **Figures** (graphics): crop them from the original as vector PDFs. First find the caption with
  `pdftool find orig.pdf "Figure 3:"`, then read the figure's rough rect off a render
  (`y_pt = pixel_y × 72 / dpi`) and run `pdftool crop orig.pdf <page> x0 ytop0 x1 ytop1 figures/fig3.pdf`.
  The tool trims to the ink bbox, so a loose rect is fine. Include it at `width=\textwidth` (or the
  original's width) and check it with `render`.
- **Figures that are really typeset tables or text** (LightRAG Figure 2: a cost table with text
  wrapped around it): retype them so the caption and labels are real text. Use `wrapfigure` if the
  original wraps text around it.
- **Tables**: always retype them. Copy every number exactly, mark winners exactly like the original
  (underline/bold), and keep row and column headers in English. A table as wide as the text block
  → `\resizebox{\textwidth}{!}{…}`.
- **Table font size**: tables in the original are often shrunk. Compare the width of one table line
  with `pdftool find` in both PDFs and scale (LightRAG case-study tables: `\fontsize{7.7}{8.8}`,
  `\tabcolsep` 5.16pt, columns 0.129/0.816 `\textwidth`).
- **Placement**: use the original's position (`[t]` for top-of-page floats, `[h]` in appendix flows).
  If a float drifts a page because the text is longer, that is acceptable; report it. Don't hack it
  with `\vspace` or by moving text.
- **Heading right before a `wrapfigure`**: wrapfig breaks LaTeX's keep-with-next behavior, so the
  heading can be stranded on the last line of a page. Put `\needspace{8\baselineskip}` before the
  heading. The template defines `\needspace` inline, so no package is needed.

## 6. LaTeX gotchas we already hit

- `\hyphenpenalty=10000` (English hyphenation patterns mangle Vietnamese syllables) **plus**
  `\exhyphenpenalty=50`. With 10000 for both, English compounds such as "Retrieval-Augmented" can't
  break and the lines stretch badly. Also set `\emergencystretch=3em`, `\tolerance=2000`.
- Inside `p{}` cells, separate blocks with `\par\vspace{4pt}`. `\newline\vspace{4pt}` puts the gap
  after the wrong line.
- Overfull boxes: `build.sh` lists them by size. Anything >1pt shows on the page. Fix the column
  widths, or use `\resizebox` for tables. Glossary longtable widths: 0.24/0.21/0.45 and
  0.15/0.08/0.19/0.44 `\textwidth` fit.
- Wrong cross-references in the original (LightRAG: "Appendix 7.3.2" where 7.3.1 was meant, and
  "Table 2" where Figure 2 was meant): keep the original's visible text, e.g.
  `\hyperref[sec:prompt-graph]{7.3.2}`. Mention them in the final report and don't silently fix them.
- Escape `% & _ # $` inside verbatim English (case-study tables, prompts, URLs outside `\url`).
- Use Unicode quotes “ ” ’ directly. XeLaTeX handles them.
- Read the original as a file: save `pdftool text` to `orig.txt` first. A `<(…)` process substitution
  can only be read once, which silently breaks `verify.py all`.

## 7. Environment (this Mac)

- TeX Live 2026 **basic** in `/usr/local/texlive/2026basic` and a user tree in `~/Library/texmf`.
  Check for a package with `kpsewhich foo.sty`. Installing one is a new dependency, so **ask the user
  first**, then run `tlmgr --usermode install <pkg>` (`tlmgr init-usertree` once if needed).
  Already installed: tex-gyre, lm, inconsolata, wrapfig, longtable, titlesec, fancyhdr, makecell,
  enumitem, caption, multirow, booktabs, newtx.
- **Stale xelatex format**: `array.sty` in the user tree is newer than the format's kernel, which
  gives `Undefined control sequence \vcenter@text`. The template has a guarded shim, so keep it.
  The root fix is `fmtutil-user --byfmt xelatex`; suggest it to the user rather than running it,
  because it changes their TeX setup.
- A company hook blocks `rm -rf`. Use new folder names for scratch copies. `build.sh --clean`
  removes aux files with plain `rm -f`.
- No poppler or Python PDF libraries are installed. `pdftool` (Swift and PDFKit, compiled on first
  run into `~/.cache/paper-translate/`) covers text, fonts, find, render, crop and compare. On a
  non-Mac machine, use poppler instead (`pdftotext -layout`, `pdffonts`, `pdftoppm`,
  `pdftocairo -pdf -x -y -W -H` for crops).
