# Translation style guide (EN → VI, learner-friendly)

## Contents
1. The reader
2. Keep in English / translate
3. Writing the Vietnamese
4. Worked examples (from the LightRAG translation the user accepted)
5. Fidelity rules
6. The Glossary

---

## 1. The reader

The user is a self-taught AI Engineer whose English is around IELTS 3.5. They understand much of a
paper but keep tripping over unfamiliar words and long, nested sentences. They are still learning
English and plan to read papers in English later. The translation therefore does two jobs at once:

- **The Vietnamese carries the meaning.** It uses short, clear sentences and everyday words. It must
  not read like machine output or be full of heavy Hán-Việt.
- **The English terms carry the vocabulary.** Every technical term stays in English, so the user sees
  "retrieval", "knowledge graph", "win rate" hundreds of times in context. That is how the terms
  become familiar for later reading. Translating them would "thui chột" (wither) the user's English
  for the field.

Keep this balance in mind whenever a case is not covered below. Ask: *would an AI engineer meet this
exact word again in other papers, in code, or in docs?* If yes, keep it in English.

## 2. Keep in English / translate

**Keep in English, exactly as in the original:**
- The title, author names, affiliations, emails, and the `Abstract` and `References` labels.
- **Every heading** (section, subsection, appendix), written the same way as the original
  (small caps or bold come from the layout, not from the text).
- The labels `Figure N:` and `Table N:`. Only the caption *content* is translated.
- **Run-in bold headings** at the start of paragraphs or bullets, e.g. *Graph-Enhanced Entity and
  Relationship Extraction.*, *General Aspect.*, *Low-Level Retrieval.*, RQ1–RQ4.
- Technical terms (nouns and noun phrases of the field): RAG, LLM, retrieval, indexing, knowledge
  graph, entity, relationship, node, edge, chunk, query, keyword, embedding, vector database,
  baseline, ablation, variant, benchmark, dataset, metric, win rate, ground truth, prompt, token,
  API call, overhead, fine-tune, top-k, context, framework, pipeline, end-to-end, and so on.
- The names of methods, models, datasets, baselines, metrics and evaluation dimensions
  (NaiveRAG, GPT-4o-mini, Comprehensiveness, Recall@1, …).
- **Every example**: sample queries, sample sentences, quoted model outputs, prompts, case-study
  tables (copied verbatim), and the text inside figures (figures are cropped from the original).
- **References**: verbatim, every entry.
- Table row and column headers, and units.

**Translate into Vietnamese:**
- Running text: the abstract, body, captions (after the label), footnotes, and the appendix prose.
- General academic vocabulary (enhance, significant, comprehensive, mitigate, underscore…). These
  words are translated in the text and collected into Glossary B so the user can learn them.
- Connective words and ordinary verbs: "truy xuất", "trích xuất", "đánh giá", "huấn luyện", "so sánh".

**Borderline cases:**
- A word that is a fixed concept in the field ("context", "inference", "sampling") → English.
  A word used in its everyday sense ("the context of this study") → Vietnamese ("bối cảnh").
- Once you decide a term stays in English, keep it that way everywhere. Never switch to the
  Vietnamese word halfway through. `verify.py terms` greps for common slips; add the paper's own
  slips with `--forbid`.
- Plurals: follow Vietnamese grammar. Write "các entity" and "nhiều baseline", not "các entities".
  Keep "LLMs" only where the original writes it next to the full form,
  e.g. "large language models (LLMs)".
- "We" becomes "chúng tôi", and "our framework" becomes "framework của chúng tôi".
- Bold emphasis words that are not headings ("**First**, …") are translated and keep the bold:
  "**Thứ nhất**, …".

## 3. Writing the Vietnamese

- **Short sentences.** Split a long English sentence into 2–3 Vietnamese sentences when it chains
  clauses with "which…", "-ing…", "while…". Keep the logical order.
- **Everyday words over heavy Hán-Việt**: "giúp", "cải thiện", "dùng", "cho thấy" rather than
  "tạo điều kiện", "gia tăng", "sử dụng", "minh chứng", unless the plain word would change the meaning.
- **No over-translation.** Don't add explanations, examples or opinions. Don't make a claim softer
  or stronger than the original. Keep hedges ("có thể", "đáng kể", "khoảng") and intensifiers as they are.
- **No under-translation.** Every sentence of the original must have a counterpart. When you split
  or merge sentences, the information has to stay the same.
- Rewriting for natural Vietnamese is allowed. The reader must get the same content they would get
  from the original.
- Numbers keep the original format (1,399 · 67.6% · 2,017,886) so they match the tables and figures.
  Don't switch to the Vietnamese decimal comma.
- Citations stay exactly as written and get the colored macro: `\cit{Gao et al. (2023)}`,
  `\cit{(Edge et al., 2024)}`.
- Equations are retyped exactly. Inline symbols in the prose stay the same ($\hat{\mathcal{D}}$, $q$).
- Use Vietnamese typographic quotes only when quoting prose. English examples keep the quote style
  of the original.

## 4. Worked examples

**Abstract, first sentences**

> Retrieval-Augmented Generation (RAG) systems enhance large language models (LLMs) by integrating
> external knowledge sources, enabling more accurate and contextually relevant responses tailored to
> user needs. However, existing RAG systems have significant limitations, including reliance on flat
> data representations and inadequate contextual awareness, which can lead to fragmented answers that
> fail to capture complex inter-dependencies.

✗ Over-translated, one heavy sentence:
"Các hệ thống Sinh văn bản Tăng cường Truy xuất (RAG) nâng cao các mô hình ngôn ngữ lớn bằng việc
tích hợp các nguồn tri thức ngoại vi, tạo điều kiện cho các phản hồi chính xác hơn và phù hợp hơn về
mặt ngữ cảnh được điều chỉnh theo nhu cầu người dùng."

✓ Accepted:
"Các hệ thống Retrieval-Augmented Generation (RAG) cải thiện large language models (LLMs) bằng cách
tích hợp thêm các nguồn tri thức bên ngoài. Nhờ đó, LLM đưa ra câu trả lời chính xác hơn, sát context
hơn và phù hợp với nhu cầu của người dùng. Tuy nhiên, các hệ thống RAG hiện nay còn những hạn chế lớn.
Chúng dựa vào flat data representation và chưa đủ khả năng hiểu context, nên có thể tạo ra câu trả lời
rời rạc, không nắm được các inter-dependency phức tạp giữa các thông tin."

The accepted version splits the sentences, keeps the terms (RAG, LLM, context, flat data
representation, inter-dependency) in English, and uses plain verbs (cải thiện, dựa vào, nắm được).

**Method bullet: run-in heading and example kept in English**

> • Extracting Entities and Relationships. R(·): This function prompts a LLM to identify entities
> (nodes) and their relationships (edges) within the text data. For instance, it can extract entities
> like "Cardiologists" and "Heart Disease," …

✓ `\item \textbf{Extracting Entities and Relationships}. $\mathrm{R}(\cdot)$: Hàm này prompt LLM để
nhận diện các entity (node) và relationship giữa chúng (edge) trong dữ liệu văn bản. Ví dụ, từ câu
"Cardiologists assess symptoms to identify potential heart issues.", hàm có thể trích xuất các entity
như "Cardiologists" và "Heart Disease", …`

**Results paragraph: numbers and names untouched**

> … in the largest dataset (Legal), the disparity widens significantly, with baseline methods
> achieving only about 20% win rates compared to the dominance of LightRAG. This trend underscores …

✓ "… ở dataset lớn nhất (Legal), khoảng cách tăng mạnh: các baseline chỉ đạt khoảng 20\% win rate,
trong khi LightRAG chiếm ưu thế rõ rệt. Xu hướng này cho thấy …"

## 5. Fidelity rules

- Keep the same order of paragraphs, bullets, equations, figures and tables, and the same
  numbering. Retype equations exactly.
- Copy every table number exactly. `verify.py numbers` checks each number in your tables
  against the original text.
- Keep the original's mistakes (wrong cross-reference numbers, typos in names) as they are visible
  in the original, and list them in the final report. The reader should see what a reader of the
  original sees.
- Footnotes of the original are translated. **Never add translator footnotes or inline glosses.**
  The user chose to keep the reading flow clean, and all learning help goes into the Glossary.
- Work page by page through `orig.txt`. After each section, check that every paragraph of the
  original has a counterpart; skipped paragraphs are the most common silent failure. PDF text
  extraction breaks words at line ends ("representa-\ntions") and garbles math. Read the
  rendered page for equations and table layout, and use the text for wording.

## 6. The Glossary (end of document, after the Appendix)

Put it on a new page under `\section*{Glossary}`, opening with one italic line saying it is the
translator's addition and not part of the original. The template has both tables.

**A. Technical Terms** (~40–60 rows). Columns: *Term | Nghĩa | Trong bài này*.
- Include every term kept in English that a learner might not know, plus core acronyms written out.
- *Nghĩa* is a short Vietnamese meaning. *Trong bài này* is 1–2 concrete sentences on how *this*
  paper uses the term (the model used, the size, the figure where it appears).
- Order: fundamentals → method → experiments/evaluation, roughly in order of first appearance.

**B. Academic English Words** (~25–35 rows). Columns: *Word | Loại | Nghĩa | Câu trong bài*.
- Pick general academic words that the reader probably doesn't know yet and that recur across
  papers: leverage, facilitate, mitigate, underscore, intricate, nuanced, overarching, trade-off,
  disparity, incur, exorbitant, … Skip words they surely know (important, method, use).
- *Loại* is n / v / adj / adv. *Câu trong bài* is the real sentence, or a "…"-shortened fragment,
  copied verbatim from the original (check with `grep` on `orig.txt`). Set it in italics.
- Seeing each word inside its real sentence is the point: the user learns it in context.
