---
name: paper-translate
description: Translate a research paper PDF (arXiv, conference, journal) into Vietnamese as a LaTeX→PDF that mirrors the original's layout and fonts, keeps technical terms, headings, examples and references in English, and ends with a learning Glossary — written for a self-taught Vietnamese AI engineer (~IELTS 3.5) who wants to keep building English terminology. Use this skill whenever the user wants a paper, bài báo, research article, arXiv PDF or link — or part of one — translated into Vietnamese ("dịch paper này", "dịch sang tiếng Việt", "bản dịch tiếng Việt", "translate this paper to Vietnamese"), even if they only say "dịch" and point at a PDF. Also use it to fix, re-check or extend an existing *_vi.tex / *_vi.pdf translation, or to translate just an abstract or a section in the same style.
---

# Paper Translate (EN → VI)

The output is a folder `<Name>_vi/` next to the source PDF, containing `<Name>_vi.tex`,
`figures/` (vector crops from the original) and `<Name>_vi.pdf`. A reader holding the original and
the translation side by side should see the same pages: same fonts, same page frame, headings and
floats in the same places, the same content. The running text is in plain Vietnamese and the
field's English terms are left in place. `<Name>` is the method's or paper's short name
(LightRAG, STAIR).

**Who reads it.** A self-taught AI Engineer (~IELTS 3.5) who understands most of a paper but
stumbles on new words and long sentences. They are still learning English and will read papers
in English later. The Vietnamese carries the meaning, and the English terms carry the vocabulary
they need to grow. Read `references/style-guide.md` before translating anything, because it
explains this balance in detail and shows worked examples the user accepted.

## Defaults the user already chose (don't ask again)

| Decision | Default |
|---|---|
| Output | LaTeX → PDF with `xelatex`, folder `<Name>_vi/` next to the source PDF |
| Fonts | **the original's font family**; if it lacks Vietnamese glyphs, use its extended clone (Times/Nimbus → TeX Gyre Termes, CM → Latin Modern); math stays CM |
| Layout | same paper size, page frame, font sizes and leading, heading style, float positions, title block, arXiv stamp |
| Kept in English | title, authors, every heading, `Figure N:`/`Table N:` labels, run-in bold heads, technical terms, metric/dataset/model/baseline names, **all examples** (queries, sample sentences, prompts, case-study tables verbatim), text in figures, References |
| Learning aids | **only a Glossary at the end** (A: technical terms, B: academic words with the real sentence from the paper). No inline glosses and no translator footnotes |
| Original's mistakes | kept as printed (e.g. a wrong cross-reference number), then listed in the report |

Ask only when the request departs from these defaults or the paper forces a real choice:
for example, a scanned PDF with no text layer, a 40-page appendix where translating only the main
body would make sense, or the user asking for a different output.

## Tools in this skill

Set `SK=<directory of this SKILL.md>`. Use the session scratchpad for work files (`W`).

- `$SK/scripts/pdftool`: Swift/PDFKit helper, compiled on first run. Commands: `info`
  (pages, size, fonts with suggested replacements), `text`, `find` (string → page and rect),
  `compare` (same strings in two PDFs → drift), `frame` (header rule, text block, page number,
  margins measured from pixels), `render`, `crop` (rough rect → tight vector PDF), `tile`, `pair`.
  Rects are in pt with y measured from the top of the page.
- `$SK/scripts/build.sh <file.tex> [--clean]`: runs xelatex twice, then reports errors, missing
  glyphs, overfull boxes and undefined refs.
- `python3 $SK/scripts/verify.py all|numbers|structure|terms|layout …`: fidelity checks
  (table numbers against the original, counts, English headings, translated-term slips, page drift).
- `$SK/assets/template.tex`: the full preamble with every fix we needed, tuned to ICLR, plus the
  title block, References list and both Glossary tables.
- `$SK/references/style-guide.md`: what stays English, how to write the Vietnamese, examples,
  and the Glossary rules. **Read it every time.**
- `$SK/references/layout-fonts.md`: font mapping, how to measure the page frame, conference
  presets, float rules, LaTeX gotchas, and notes on this Mac's TeX setup. Read it when you set up
  the preamble or when the layout doesn't match.

## Workflow

### 1. Inspect the original
```bash
T=$SK/scripts/pdftool
OUT=<paper dir>/<Name>_vi; mkdir -p $OUT/figures
$T info  paper.pdf                    # page count, paper size, fonts → font mapping
$T text  paper.pdf > $W/orig.txt      # the source text, always saved to a file
$T render paper.pdf $W/orig 80        # page images
$T frame paper.pdf 2                  # page-frame numbers from a plain text page
```
Look at every page (use `tile` to combine 2–4 pages per image) to learn the structure: which
template, how many columns, which figures are graphics (to crop) and which are typeset
tables or text (to retype), wrapped floats, case-study tables, appendix, title-page footnotes,
the arXiv stamp.

### 2. Post a short plan, then continue
In one message: output path, detected template and font mapping, counts (sections, figures to
crop, tables to retype, references), special elements, and any genuine question. Unless something
needs the user's decision, go ahead. The defaults above are already approved.

### 3. Crop the figures
For each graphic figure, run `$T find paper.pdf "Figure N:"` to locate it, read its rough rect
from the render (`pt = pixel × 72 / dpi`), then
`$T crop paper.pdf <page> x0 ytop0 x1 ytop1 $OUT/figures/figN.pdf`. The crop trims to the ink, so
a loose rect is fine. Render each crop to check it.

### 4. Preamble and page frame
Copy `assets/template.tex` to `$OUT/<Name>_vi.tex`. Adjust the blocks marked `<<FONT>>` and
`<<LAYOUT>>` to match the original, using the font table and the presets in
`references/layout-fonts.md`. The usual traps:
- Conference styles redefine the font sizes. ICLR and NeurIPS use 10/11pt, while article's default
  is 10/12. Without the size block the translation gets longer and drifts from page 2 on.
- The text-block `top`, `headsep` and `footskip` come from the `frame` numbers, not from memory.
- Keep the guarded `\vcenter@text` shim, the `\needspace` macro and the Vietnamese line-breaking
  settings as they are.

### 5. Translate, skeleton first
1. Write the whole document structure first: every heading (in English, exactly as printed),
   every float with its label and an empty caption, the equations, and the References copied
   verbatim. Then run `verify.py structure`. It should already match the original's counts.
2. Fill in the text section by section, reading `orig.txt` page by page (`$T text paper.pdf 3-4`
   gives a range), with one Edit per section. Keep a running list of terms you have decided to
   keep in English and stay consistent with it.
3. Retype tables with every number copied exactly, winners marked exactly as in the original, and
   headers in English. Copy case-study tables verbatim.
4. After each section, check paragraph by paragraph that nothing was skipped. Skipped paragraphs
   are the most common silent failure.

### 6. Glossary
On a new page after the Appendix: A (40–60 technical terms: term, short Vietnamese meaning, how
this paper uses it) and B (25–35 academic words: word, part of speech, meaning, the real sentence
from the paper in italics). The rules are in the style guide, §6. Copy every example sentence
from `orig.txt` verbatim.

### 7. Build and verify
```bash
$SK/scripts/build.sh $OUT/<Name>_vi.tex
python3 $SK/scripts/verify.py all    $W/orig.txt $OUT/<Name>_vi.tex
python3 $SK/scripts/verify.py layout paper.pdf $OUT/<Name>_vi.pdf $OUT/<Name>_vi.tex
$T frame $OUT/<Name>_vi.pdf 2                                   # compare with step 1
$T compare paper.pdf $OUT/<Name>_vi.pdf "<title line>" "<first author>" "Abstract" "1 Introduction"
$T pair paper.pdf N $OUT/<Name>_vi.pdf M $W/pair_N.png 80      # one per page, then look at it
```
**Done means:**
- build: 0 errors, 0 missing glyphs, no overfull box > 1pt, no undefined references;
- `numbers` OK, and figure/table/equation/reference counts equal to the original;
  headings in English; every `terms` hit reviewed (keep the English term unless the Vietnamese
  word is used in its ordinary sense);
- the page frame (`frame`) within ~1pt of the original, page-1 items within ~1–2pt; `layout`
  drift only *gradual* (Vietnamese runs longer). A constant offset from the first pages is a
  frame or size bug, so fix it;
- every page looked at side by side with the original: no stranded heading at a page bottom,
  no overflowing table, crisp figures, floats in the original's order.

Finally, run `build.sh … --clean` to remove the aux files, keeping only `.tex`, `figures/` and `.pdf`.

### 8. Report to the user (in Vietnamese)
Keep it short and in this order:
1. The PDF path and its page count (translation pages + Glossary pages), plus the `.tex` and
   `figures/` paths and the rebuild command.
2. The fonts used and why (same design as the original, extended for Vietnamese).
3. What was kept in English (one line), and what the Glossary contains.
4. Verification results as numbers: table values checked, counts, glyphs, frame offsets.
5. Deviations from the original: the original's own mistakes that were kept, floats that moved a
   page, known font differences (e.g. real versus fake small caps).
6. Changes made on the user's machine (installed packages and so on). Installing a TeX package
   counts as a new dependency, so ask before doing it.

## Other kinds of request
- **A paragraph, abstract or section in chat**: apply the style guide and answer in the chat
  without LaTeX. Offer the full PDF only if it seems useful.
- **Fix or extend an existing `*_vi.tex`**: read it first and keep its conventions, then re-run
  `build.sh` and `verify.py` and re-check the pages you touched against the original.
- **Not macOS**: `pdftool` needs PDFKit. Use poppler instead (`pdftotext`, `pdffonts`,
  `pdftoppm`, `pdftocairo -pdf -x -y -W -H` for crops). The rest of the workflow stays the same.
