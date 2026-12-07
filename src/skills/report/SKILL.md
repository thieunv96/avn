---
name: report
description: Writes a report for people (model or experiment results, progress, a technical investigation) as Markdown, Excel or HTML slides, in the language the user picks. Use when the user asks for a report, a summary for a manager or customer, or a comparison of results. Not for the end-of-task summary in chat.
argument-hint: [what to report, for whom]
---

# Report: ask the form, then show the results

## 1. Brief

Ask in one AskUserQuestion call, made on its own:

- Format, multiSelect, options in this order: Markdown, Excel, HTML slides; mark Markdown as
  recommended.
- Language: Vietnamese, English, Japanese; mark the conversation's language as recommended.

Skip a question only when the request already names that format or language. Add the reader and
the goal (the decision or question the report serves) to the same call only when the request and
the conversation do not show them. An error, an empty answer or a timeout is not an answer: then,
or when AskUserQuestion is unavailable (headless run, subagent), ask in plain text, end the turn
and wait.

| Reader | Give them | Length |
| --- | --- | --- |
| The user | results, comparisons, next actions, method in brief | as the task needs |
| Manager | conclusion, three key numbers, the one chart that decides, risks, the ask | shortest |
| Customer or partner | outcome and benefit, formal tone, no internals | short |

## 2. Data first

Work in `reports/<yyyy-mm-dd>/<short-name>/` in the repository, where `<short-name>` is a few
kebab-case words naming the topic. Put every number in `data/*.csv` there before writing; no
format states a number that is not in `data/`.

## 3. Content, every format

- Results and what they mean, not the steps taken: the answer to the goal first, then the
  evidence, then risks and the next action.
- Evidence over claims: each statement rests on a number, chart or table from `data/`.
- Three or more comparable values become a table or a chart, never a sentence.
- Write in the chosen language; code, identifiers, units and technical terms stay as they are.
  Terms follow `.claude/rules/profile.md`; for another reader, explain each term where it is used.

## 4. Build each chosen format

Load its skill with the Skill tool and follow it, from the same data, into the same folder:

| Format | Skill | File |
| --- | --- | --- |
| Markdown | `report-md` | `report.md` |
| Excel | `report-excel` | `report.xlsx` |
| HTML slides | `report-html` | `slides.html` |

## 5. Deliver

Run each format skill's check, then list every path you wrote.
