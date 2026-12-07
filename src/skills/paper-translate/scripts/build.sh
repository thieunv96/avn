#!/usr/bin/env bash
# usage: build.sh <file.tex> [--clean]
# Runs xelatex twice (stops on first error) and prints a short health report of the log:
# errors, missing Vietnamese glyphs, overfull boxes, undefined refs, page count.
# Exit code 1 if there is an error, a missing glyph, or no PDF.
# --clean removes aux/log/out/toc files after a successful build.
set -uo pipefail
[[ $# -ge 1 ]] || { echo "usage: build.sh <file.tex> [--clean]"; exit 2; }
tex="$1"; clean="${2:-}"
dir="$(cd "$(dirname "$tex")" && pwd)"; base="$(basename "$tex" .tex)"
cd "$dir" || exit 2

for pass in 1 2; do
  xelatex -interaction=nonstopmode -halt-on-error "$base.tex" > /dev/null 2>&1 || break
done
log="$base.log"
[[ -f "$log" ]] || { echo "!! no log written — is xelatex installed?"; exit 1; }

status=0
echo "== $dir/$base.tex"
if out=$(grep -m1 -o 'Output written on .*' "$log"); then echo "   $out"; else echo "!! no PDF written"; status=1; fi

errors=$(grep -c '^!' "$log")
if [[ $errors -gt 0 ]]; then
  status=1
  echo "!! $errors error(s):"
  grep -A4 '^!' "$log" | head -30 | sed 's/^/   /'
fi

missing=$(grep -c 'Missing character' "$log")
if [[ $missing -gt 0 ]]; then
  status=1
  echo "!! $missing missing glyph(s) — the font lacks these characters (wrong font for Vietnamese?):"
  grep -o 'Missing character: There is no .* in font [^!]*' "$log" | sort | uniq -c | sort -rn | head -15 | sed 's/^/   /'
fi

fontwarn=$(grep -cE "Font .* not found|fontspec error|Package fontspec Warning: Font" "$log")
[[ $fontwarn -gt 0 ]] && { echo "!! font warnings:"; grep -E "Font .* not found|fontspec error|Package fontspec Warning: Font" "$log" | sort -u | head -10 | sed 's/^/   /'; }

overfull=$(grep -c '^Overfull \\hbox' "$log")
if [[ $overfull -gt 0 ]]; then
  echo "-- $overfull overfull hbox(es) (largest first; >1pt is visible):"
  grep '^Overfull \\hbox' "$log" \
    | sed -E 's/^Overfull \\hbox \(([0-9.]+)pt too wide\) (.*)$/\1pt  \2/' \
    | sort -rn | head -10 | sed 's/^/   /'
fi
overv=$(grep -c '^Overfull \\vbox' "$log"); [[ $overv -gt 0 ]] && echo "-- $overv overfull vbox(es) (float/table taller than page?)"

undef=$(grep -E "LaTeX Warning: (Reference|Citation) .* undefined" "$log" | sort -u)
[[ -n "$undef" ]] && { echo "-- undefined references:"; echo "$undef" | head -10 | sed 's/^/   /'; }
grep -q 'Label(s) may have changed' "$log" && echo "-- labels changed: run build again"
grep -q 'Undefined control sequence.*vcenter@text\|\\vcenter@text' "$log" && \
  echo "!! \\vcenter@text error: stale xelatex format — keep the shim from assets/template.tex (see references/layout-fonts.md)"

if [[ $status -eq 0 ]]; then
  echo "== OK (errors 0, missing glyphs 0)"
  if [[ "$clean" == "--clean" ]]; then rm -f "$base".{aux,log,out,toc,lof,lot,fls,fdb_latexmk,synctex.gz}; echo "   cleaned aux files"; fi
fi
exit $status
