#!/usr/bin/env python3
"""Fidelity checks for a translated paper (stdlib only).

usage:
  verify.py all       <orig.txt> <file_vi.tex> [--forbid "a,b,c"]
  verify.py numbers   <orig.txt> <file_vi.tex>   numbers in the .tex tables must exist in the original
  verify.py structure <orig.txt> <file_vi.tex>   Figure/Table/equation/reference counts, headings in English
  verify.py layout    <orig.pdf> <file_vi.pdf> <file_vi.tex>
                                                 page/position drift of every heading and Figure/Table caption
  verify.py terms     <file_vi.tex> [--forbid "a,b,c"]
                                                 Vietnamese renderings of terms that should stay English

<orig.txt> = output of `pdftool text <orig.pdf>`. Everything after "\\section*{Glossary}" in the
.tex is ignored (the glossary is supposed to contain Vietnamese meanings of terms).
Results are hints for a human/agent to look at, not hard failures, except where marked "!!".
"""
import re
import sys
from collections import Counter

VI_CHARS = re.compile(r"[ăâđêôơưạảấầẩẫậắằẳẵặẹẻẽếềểễệỉịọỏốồổỗộớờởỡợụủứừửữựỳỵỷỹ]", re.I)

# Vietnamese renderings that usually mean an English term was translated by mistake.
# Words that are ordinary Vietnamese in other senses (e.g. "độ chính xác") are left out on purpose.
DEFAULT_FORBID = [
    "đồ thị tri thức", "thực thể", "truy vấn", "chỉ mục", "mô hình ngôn ngữ lớn",
    "tinh chỉnh", "học tăng cường", "mạng nơ-ron", "mạng nơron", "bộ mã hóa", "bộ giải mã",
    "cơ chế chú ý", "tập dữ liệu", "bộ dữ liệu", "điểm chuẩn", "đường cơ sở", "siêu tham số",
    "hàm mất mát", "tỷ lệ thắng", "tỉ lệ thắng", "ngữ cảnh", "vectơ nhúng", "véc-tơ nhúng",
    "cửa sổ ngữ cảnh", "mô hình nền tảng", "học có giám sát", "học không giám sát",
    "tiền huấn luyện", "lời nhắc", "câu lệnh nhắc", "đồ thị con", "khối văn bản",
]

NUM = re.compile(r"(?<![\w.])(?:\d{1,3}(?:,\d{3})+|\d+)(?:\.\d+)?%?")


def read(p):
    with open(p, encoding="utf-8") as f:
        return f.read()


def body_of(tex):
    """Translation part only: drop comments and everything from the Glossary on."""
    m = re.search(r"\\section\*?\{Glossary\}", tex)
    if m:
        tex = tex[: m.start()]
    return "\n".join(re.sub(r"(?<!\\)%.*", "", line) for line in tex.split("\n"))


def skip_group(s, i):
    """s[i] == '{' -> index after the matching '}'."""
    depth = 0
    for j in range(i, len(s)):
        if s[j] == "{":
            depth += 1
        elif s[j] == "}":
            depth -= 1
            if depth == 0:
                return j + 1
    return len(s)


def table_blocks(tex):
    """(start_line, content) of every tabular-like environment, without the column spec."""
    out = []
    for m in re.finditer(r"\\begin\{(tabular\*?|tabularx|longtable)\}", tex):
        env = m.group(1)
        i = m.end()
        if env in ("tabular*", "tabularx"):  # width argument first
            i = skip_group(tex, tex.index("{", i))
        if i < len(tex) and tex[i] == "[":
            i = tex.index("]", i) + 1
        i = skip_group(tex, tex.index("{", i))  # column spec
        end = tex.find("\\end{" + env + "}", i)
        out.append((tex.count("\n", 0, m.start()) + 1, tex[i:end]))
    return out


def clean_cell_text(s):
    s = re.sub(r"\\(cmidrule|cline)(\([^)]*\))?\{[^{}]*\}", " ", s)
    s = re.sub(r"\\multicolumn\{\d+\}\{[^{}]*\}", " ", s)
    s = re.sub(r"\\multirow\{\d+\}\{[^{}]*\}", " ", s)
    s = re.sub(r"\\(vspace|hspace|rule|setlength|renewcommand|arraystretch)\*?(\{[^{}]*\})+", " ", s)
    s = re.sub(r"\\\\\[[^\]]*\]", " ", s)
    s = re.sub(r"\\makecell\[[^\]]*\]", " ", s)
    s = re.sub(r"\\[a-zA-Z]+", " ", s)  # remaining command names
    s = s.replace("{,}", ",")             # 1{,}000 -> 1,000
    s = s.replace("\\%", "%")
    return s


def numbers(orig_txt, tex):
    orig = Counter(NUM.findall(read(orig_txt).replace("−", "-")))
    orig_nopct = Counter(n.rstrip("%") for n in orig.elements())
    body = body_of(read(tex))
    total, bad = 0, []
    blocks = table_blocks(body)
    for line, block in blocks:
        cnt = Counter(NUM.findall(clean_cell_text(block)))
        for n, c in cnt.items():
            total += c
            have = orig.get(n, 0) or orig_nopct.get(n.rstrip("%"), 0)
            if have < c:
                bad.append((line, n, c, have))
    print(f"[numbers] {total} numbers in {len(blocks)} table(s) checked against the original text")
    if bad:
        print("!! numbers that appear more often in the translation than in the original (typo?):")
        for line, n, c, have in bad:
            print(f"   table at line {line}: '{n}' x{c} (original has x{have})")
    else:
        print("   OK: every table number exists in the original")
    return not bad


def structure(orig_txt, tex):
    orig = read(orig_txt)
    body = body_of(read(tex))
    ok = True
    for kind in ("Figure", "Table"):
        o = sorted({int(n) for n in re.findall(rf"(?m)^\s*{kind}\s+(\d+)\s*:", orig)})
        print(f"[structure] original {kind}s with captions: {len(o)} {o}")
    caps = len(re.findall(r"\\caption\{", body))
    figs = len(re.findall(r"\\begin\{(figure\*?|wrapfigure)\}", body))
    tabs = len(re.findall(r"\\begin\{table\*?\}", body))
    print(f"            translation: {caps} \\caption, {figs} figure env, {tabs} table env")
    eqs = len(re.findall(r"\\begin\{(equation|align|gather|multline)\}", body))
    print(f"            numbered equation environments: {eqs}  (compare with (1),(2),... in the original)")
    refs = re.search(r"\\section\*?\{References\}(.*?)(\\end\{list\}|\\end\{thebibliography\}|\\clearpage|\\section)", body, re.S)
    if refs:
        n_refs = len(re.findall(r"\\(item|bibitem)\b", refs.group(1)))
        print(f"            reference entries: {n_refs}")
    heads = re.findall(r"\\(section|subsection|subsubsection|paragraph)\*?\{([^}]*)\}", body)
    vi = [(k, t) for k, t in heads if VI_CHARS.search(t)]
    print(f"            headings: {len(heads)}")
    if vi:
        ok = False
        print("!! headings that are not English (headings must stay as in the original):")
        for k, t in vi:
            print(f"   \\{k}{{{t}}}")
    if re.search(r"\\renewcommand\{\\(figurename|tablename|abstractname|refname)\}", body):
        ok = False
        print("!! \\figurename/\\tablename/... renamed — labels must stay 'Figure', 'Table', 'Abstract', 'References'")
    return ok


def terms(tex, forbid):
    lines = body_of(read(tex)).split("\n")
    hits = []
    for term in forbid:
        pat = re.compile(r"(?<![\wÀ-ỹ])" + re.escape(term) + r"(?![\wÀ-ỹ])", re.I)
        for i, line in enumerate(lines, 1):
            if pat.search(line):
                j = pat.search(line).start()
                hits.append((term, i, line[max(0, j - 40): j + 50].strip()))
    print(f"[terms] {len(forbid)} Vietnamese renderings searched in the body (glossary excluded)")
    if hits:
        print("-- possible translated terms (keep the English term unless it is ordinary Vietnamese here):")
        for term, i, snip in hits[:60]:
            print(f"   line {i}: [{term}] …{snip}…")
        if len(hits) > 60:
            print(f"   ... {len(hits) - 60} more")
    else:
        print("   OK: none found")
    return not hits


def plain(title):
    t = title.replace("\\&", "&").replace("~", " ").replace("\\%", "%")
    t = re.sub(r"\\[a-zA-Z]+\*?", "", t)
    return re.sub(r"\s+", " ", t.replace("{", "").replace("}", "")).strip()


def layout(orig_pdf, vi_pdf, tex):
    """Numbered headings + 'Figure N:'/'Table N:' -> pdftool compare (page/position drift)."""
    import os
    import subprocess
    body = body_of(read(tex))
    items, sec, sub, subsub, fig, tab, appendix = [], 0, 0, 0, 0, 0, False
    pat = re.compile(r"\\appendix\b|\\(section|subsection|subsubsection)(\*?)\{((?:[^{}]|\{[^{}]*\})*)\}"
                     r"|\\begin\{(figure\*?|wrapfigure|table\*?)\}")
    for m in pat.finditer(body):
        if m.group(0).startswith("\\appendix"):
            appendix, sec = True, 0
            continue
        if m.group(4):
            if m.group(4).startswith("table"):
                tab += 1
                items.append(f"Table {tab}:")
            else:
                fig += 1
                items.append(f"Figure {fig}:")
            continue
        level, star, title = m.group(1), m.group(2), plain(m.group(3))
        if star:
            continue
        if level == "section":
            sec, sub, subsub = sec + 1, 0, 0
        elif level == "subsection":
            sub, subsub = sub + 1, 0
        else:
            subsub += 1
        s = chr(64 + sec) if appendix else str(sec)
        num = {"section": s, "subsection": f"{s}.{sub}", "subsubsection": f"{s}.{sub}.{subsub}"}[level]
        items.append(f"{num} {title}")
    tool = os.path.join(os.path.dirname(os.path.abspath(__file__)), "pdftool")
    print(f"[layout] {len(items)} headings/captions: position in original vs translation", flush=True)
    r = subprocess.run([tool, "compare", orig_pdf, vi_pdf, "-"], input="\n".join(items), text=True)
    return r.returncode == 0


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 2
    forbid = list(DEFAULT_FORBID)
    if "--forbid" in argv:
        k = argv.index("--forbid")
        forbid += [t.strip() for t in argv[k + 1].split(",") if t.strip()]
        argv = argv[:k] + argv[k + 2:]
    cmd = argv[1]
    if cmd == "numbers" and len(argv) == 4:
        return 0 if numbers(argv[2], argv[3]) else 1
    if cmd == "structure" and len(argv) == 4:
        return 0 if structure(argv[2], argv[3]) else 1
    if cmd == "layout" and len(argv) == 5:
        return 0 if layout(argv[2], argv[3], argv[4]) else 1
    if cmd == "terms" and len(argv) == 3:
        return 0 if terms(argv[2], forbid) else 1
    if cmd == "all" and len(argv) == 4:
        r = [numbers(argv[2], argv[3]), structure(argv[2], argv[3]), terms(argv[3], forbid)]
        return 0 if all(r) else 1
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
