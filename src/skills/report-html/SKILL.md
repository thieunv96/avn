---
name: report-html
description: Builds a report as one self-contained HTML slide deck (few full-screen slides on a soft light-orange background, with an agenda, numbered slides, diagrams, charts and short comparison tables). Use for the HTML output of /report, or when the user asks for an HTML report or slides to open in a browser.
---

# HTML slides: few slides, one message each

Called without `/report`: settle its brief and data first (steps 1–2 of the `report` skill).

## 1. Principles

- One slide, one message: a short title, one line of about eight words, states it.
- Show, don't just tell: a diagram, chart or table before words.
- Clarity over complexity: keep only what supports the message.
- Evidence over claims: every claim rests on data shown on the slide.
- Logic over decoration: structure and flow; no effects, icons or ornaments.

## 2. Flow

About ten slides at most: the title, the agenda and up to eight content slides. Merge slides that
carry the same message, drop any that does not support the takeaway, and leave detail to
`report.md` or the workbook when one is built.

- Slide 1: the title and the takeaway in one line.
- Slide 2, Agenda: the parts below with their slide numbers, each line a link to its first slide.
- The parts, skipping one with nothing to show:
  1. Context: the problem and the goal; before and after side by side when there is one.
  2. Results and evidence: the charts, tables and diagrams that prove the point.
  3. Changes and updates: what changed or was decided, next actions, risks.

## 3. Pick the form of each block: the first that fits wins

1. Diagram (inline SVG) for a workflow, pipeline, architecture or other linked parts: boxes left
   to right, labelled arrows, nine boxes at most.
2. Chart (inline SVG) for numbers: items compared → bar; several measures per item → grouped
   bar; change over time or epochs → line; two measures related → scatter; before and after →
   two charts side by side on the same scale. The title states the takeaway, axes carry units,
   values are labelled directly, bars start at zero.
3. Table: five columns at most; prefer comparisons (A vs B, before vs after, ours vs baseline);
   highlight the best value.
4. List: six short bullets per slide at most, one line each.
5. Text: only when nothing above fits; one or two short sentences, no explanation.

## 4. Page

- Each slide is a `<section id="s1">`, `s2`, … that fills the screen (`width: 100%`,
  `height: 100vh`; `100vw` adds a horizontal scrollbar). Slides snap on scroll; arrow keys, Page
  Up/Down and Space move between them; one slide per page when printed.
- Title band across the top, set apart from the content by a shade darker than the background
  and a thin rule: the part name and `N / total` on one side, the title below. The content area
  fills the rest of the width and height (sizes in `vw` and `vh`), never a small block centred
  in empty space; a comparison uses two columns; charts and tables sit on white cards.
- Soft light-orange background (such as `#FDF3E7`), dark text; one accent colour that stands out
  on it, greys for the rest; a series keeps its colour on every slide.
- Font sizes scale with the screen (`clamp()` with `vw`); system font stack; body text at least
  20px on a 1366px-wide screen. One file: inline CSS, SVG and a few lines of JS, nothing loaded
  from the network.

## 5. Check

- The file opens offline; every number traces to `data/`; each slide carries one message; about
  ten slides; each agenda link opens its slide; each content slide has its title band.
- At 1920×1080 and 1366×768 no slide overflows or clips, and the content fills the slide:
  screenshot each `#sN` with a headless browser when one is available, saving the images in the
  session scratchpad, not in the report folder.
