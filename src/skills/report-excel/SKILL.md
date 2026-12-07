---
name: report-excel
description: Builds a report as an Excel workbook (.xlsx) with two sheets, Summary and Detail, laid out for quick reading. Use for the Excel output of /report, or when the user asks for results or a report in Excel.
---

# Excel report: Summary and Detail

Called without `/report`: settle its brief and data first (steps 1–2 of the `report` skill).

## 1. Sheets

Exactly two, in this order, named in the report's language (Summary and Detail in English):

1. Summary, top to bottom:
   - the report name, date and data source in the first rows;
   - the conclusion in one or two lines;
   - three to seven key numbers as a small table: metric | value | unit | note;
   - one comparison table of the items that matter, sorted by the metric the goal cares about;
   - risks and next actions, one per row.
2. Detail: all data from `data/*.csv`, one table per file, stacked with a bold title row and one
   blank row between tables; one header row, one record per row.

## 2. Layout

- Most important first: key columns on the left, rows sorted by importance.
- Header rows bold on a light grey fill. A sheet that holds one table gets its panes frozen below
  the header and an autofilter (a sheet has one of each).
- Numbers stored as numbers, with a format that matches their precision (`0.00`, `#,##0`, `0.0%`
  for a fraction such as 0.59); units in the header, never in the cell.
- Column widths fit the content (about 60 characters at most, longer text wraps); no merged
  cells inside a table.
- One accent colour marks what matters (the best value, the key row); apart from the grey header
  fill, no other colours.
- Write values, not formulas, unless the user asks for formulas.

## 3. Build

Python with `openpyxl`, reading `data/*.csv`. If `python3 -c "import openpyxl"` fails, ask the
user before installing it (CLAUDE.md §5).

## 4. Check

Reopen the file with openpyxl: exactly two sheets in order, frozen panes and an autofilter on a
single-table sheet, numeric cells hold numbers, and every number matches `data/`. Report the path.
