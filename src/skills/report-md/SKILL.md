---
name: report-md
description: Writes a new Markdown document for people to read (a report, docs, a spec, a guide, a README, notes) with diagrams, tables and lists before prose. Use whenever you create such a .md file for a request, and for the Markdown output of /report. Not for files Claude Code reads as instructions (CLAUDE.md, rules, SKILL.md, agent definitions).
---

# Markdown for people: show before you tell

For a report, `/report` runs first (format, language, data); other documents start here.

## 1. Pick the form of each piece: the first that fits wins

1. Diagram: a `mermaid` block for a workflow, pipeline, architecture, data flow, a sequence of
   calls, states, or anything with several linked parts.
   - `flowchart LR` for pipelines and data flow, `sequenceDiagram` for calls over time,
     `stateDiagram-v2` for states, `gantt` or `timeline` for plans.
   - One idea per diagram, nine nodes at most (split a bigger one), short labels, labelled
     arrows; put a label that holds brackets, quotes or symbols in double quotes:
     `A["decode (GPU)"]`.
2. Table: data with up to 8 fields (columns). Units in the header, numbers right-aligned with the
   same decimals, the best value in bold. More fields: split by theme, or keep the full data in
   `data/*.csv` or an appendix.
3. List: bullets for items that share no fields, numbered steps when order matters; one line
   each, the same grammar for every item, two levels at most.
4. Prose: only what the forms above cannot carry (a conclusion, a reason, a caveat); three
   sentences per paragraph at most.

## 2. Layout

- Title, then the point in one to three lines (the answer for a report, the purpose for docs),
  then sections whose headings say what each one shows.
- In an existing docs folder, follow its file naming, headings and link style.
- Terms follow `.claude/rules/profile.md`; with more than a few, end with a glossary table.

## 3. Check

- No paragraph carries what a diagram, table or list could; no table is wider than 8 columns.
- Every `mermaid` block starts with a diagram type and has balanced brackets and quotes.
- Links and file paths resolve.
