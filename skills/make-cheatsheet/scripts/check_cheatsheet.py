#!/usr/bin/env python3
"""Compile a cheat sheet and report whether it fits.

    python3 scripts/check_cheatsheet.py <course-folder | sheet.typ>
        [--pages 2] [--out DIR] [--dpi 110] [--cols N] [--probe]

* Compiles the sheet in place (cheatsheet.pdf next to cheatsheet.typ), with the nearest
  git root as Typst's --root so absolute `/...` imports resolve.
* Prints the page count against the limit, and how full each column of the last page is.
  Fill is measured from the text's lowest point in each column, relative to the page's text
  area (margins taken from page 1, assumed symmetric).
* Lists words that stick out past their column's right edge. Inline math and table cells don't
  wrap, so a font change can push a formula into the gutter or the next column, and Typst doesn't
  warn about it. The edge of each column is estimated from where most lines end (text is justified).
  Also lists words printed on top of each other, which catches a formula running into the next
  table cell. Both checks are heuristics: confirm each hit in the previews.
* Renders PNG previews (one per page) into --out, replacing old previews of the same sheet.
* --probe also compiles throwaway copies at 5, 5.5 and 6 pt and prints their page counts, so a
  font change can be judged before making it. Works with `#let size = ...pt` (make-cheatsheet
  template) and `cheatsheet.with(..., size: ...pt)` (older template sheets).

Needs typst and poppler (pdfinfo, pdftoppm, pdftotext).
"""
from __future__ import annotations

import argparse
import re
import shutil
import subprocess
import sys
import tempfile
import unicodedata
from collections import Counter
from pathlib import Path

PAGE = re.compile(r'<page width="([\d.]+)" height="([\d.]+)"')
WORD = re.compile(r'<word xMin="([\d.]+)" yMin="([\d.]+)" xMax="([\d.]+)" yMax="([\d.]+)">([^<]*)</word>')
COLUMNS = (  # `.*?` rather than `[^)]*`: the page line has nested parentheses (margin: (x: …, y: …))
    re.compile(r"^#set page\(.*?columns:\s*(\d+)", re.M),  # make-cheatsheet template
    re.compile(r"cheatsheet\.with\(.*?cols:\s*(\d+)"),  # older template sheets
)
SIZES = (
    re.compile(r"^(#let size = )([\d.]+)(pt)", re.M),
    re.compile(r"(cheatsheet\.with\(.*?size:\s*)([\d.]+)(pt)"),
)


def run(cmd: list[str]) -> subprocess.CompletedProcess:
    return subprocess.run(cmd, capture_output=True, text=True)


def find_root(path: Path) -> Path:
    for parent in path.parents:
        if (parent / ".git").exists():
            return parent
    return path.parent


def compile_sheet(typ: Path, pdf: Path, root: Path) -> str | None:
    """Compile; return the error text on failure, None on success."""
    r = run(["typst", "compile", "--root", str(root), str(typ), str(pdf)])
    if r.returncode != 0:
        return (r.stderr or r.stdout).strip()
    return None


def page_count(pdf: Path) -> int:
    m = re.search(r"^Pages:\s+(\d+)", run(["pdfinfo", str(pdf)]).stdout, re.M)
    return int(m.group(1)) if m else 0


Word = tuple  # (xMin, yMin, xMax, yMax, text)


def bbox(pdf: Path, page: int) -> tuple[tuple[float, float] | None, list[Word]]:
    out = run(["pdftotext", "-bbox", "-f", str(page), "-l", str(page), str(pdf), "-"]).stdout
    size = PAGE.search(out)
    words = [(*map(float, m.groups()[:4]), m.group(5)) for m in WORD.finditer(out)]
    return ((float(size.group(1)), float(size.group(2))) if size else None), words


def text_area(pdf: Path) -> tuple[float, float, float, float] | None:
    """(x0, y0, x1, y1) of the text area, from page 1's top-left text and symmetric margins."""
    page_size, first = bbox(pdf, 1)
    if not page_size or not first:
        return None
    x0 = min(w[0] for w in first)
    y0 = min(w[1] for w in first)
    return x0, y0, page_size[0] - x0, page_size[1] - y0


def in_column(words: list[Word], area, cols: int, i: int) -> list[Word]:
    x0, _, x1, _ = area
    slot = (x1 - x0) / cols
    return [w for w in words if x0 + i * slot <= w[0] < x0 + (i + 1) * slot]


def column_fill(pdf: Path, pages: int, cols: int, area) -> list[float]:
    _, y0, _, y1 = area
    last = bbox(pdf, pages)[1]
    fill = []
    for i in range(cols):
        bottoms = [w[3] for w in in_column(last, area, cols, i)]
        fill.append(0.0 if not bottoms else max(0.0, min(1.0, (max(bottoms) - y0) / (y1 - y0))))
    return fill


def overflows(pdf: Path, pages: int, cols: int, area, tolerance: float = 2.0) -> list[str]:
    """One entry per text line that ends past its column's right edge.

    Words are grouped into lines by (page, column, baseline). Justified lines all end at the
    column's edge, so the most common line end (to 0.5pt) is the edge; any line ending more
    than `tolerance` beyond it is reported.
    """
    lines: dict[tuple[int, int, int], list[Word]] = {}
    for page in range(1, pages + 1):
        words = bbox(pdf, page)[1]
        for i in range(cols):
            for w in in_column(words, area, cols, i):
                lines.setdefault((page, i, round(w[3] / 2)), []).append(w)
    found = []
    for i in range(cols):
        ends = [max(w[2] for w in ws) for (_, col, _), ws in lines.items() if col == i]
        if len(ends) < 10:
            continue
        edge = Counter(round(e * 2) / 2 for e in ends).most_common(1)[0][0]
        for (page, col, _), ws in sorted(lines.items()):
            end = max(w[2] for w in ws)
            if col == i and end > edge + tolerance:
                snippet = " ".join(w[4] for w in sorted(ws, key=lambda w: w[0]))
                snippet = snippet if len(snippet) <= 50 else "…" + snippet[-49:]
                found.append((page, col, ws[0][1],
                              f"page {page}, column {col + 1}, y≈{ws[0][1]:.0f}pt: “{snippet}” ends {end - edge:.0f}pt past the edge"))
    return [entry for *_, entry in sorted(found)]


def is_accent(text: str) -> bool:
    """Combining marks (the hat in x̂) are extracted as separate words drawn over their letter."""
    return all(unicodedata.category(ch).startswith("M") for ch in text.strip()) if text.strip() else True


def collisions(pdf: Path, pages: int, min_overlap: float = 1.5) -> list[str]:
    """Spots where words are printed on top of each other, e.g. a formula running into the next table cell."""
    hits: list[tuple[int, float, Word, Word]] = []
    for page in range(1, pages + 1):
        rows: dict[int, list[Word]] = {}
        for w in bbox(pdf, page)[1]:
            if not is_accent(w[4]):
                rows.setdefault(round(w[3] / 2), []).append(w)
        for ws in rows.values():
            ws.sort(key=lambda w: w[0])
            for a, b in zip(ws, ws[1:]):
                if a[2] - b[0] >= min_overlap and abs(a[3] - b[3]) < 1.5:
                    hits.append((page, a[1], a, b))
    spots: list[list[tuple[int, float, Word, Word]]] = []
    for hit in sorted(hits, key=lambda h: (h[0], h[1])):
        if spots and spots[-1][0][0] == hit[0] and hit[1] - spots[-1][-1][1] <= 6:
            spots[-1].append(hit)
        else:
            spots.append([hit])
    lines = []
    for spot in spots:
        page, y, a, b = spot[0]
        more = f" (+{len(spot) - 1} more nearby)" if len(spot) > 1 else ""
        lines.append(f"page {page}, y≈{y:.0f}pt: “{a[4]}” overlaps “{b[4]}”{more}")
    return lines


def render_previews(pdf: Path, out: Path, dpi: int) -> list[Path]:
    out.mkdir(parents=True, exist_ok=True)
    stem = pdf.stem
    for old in out.glob(f"{stem}-*.png"):
        old.unlink()
    run(["pdftoppm", "-r", str(dpi), "-png", str(pdf), str(out / stem)])
    return sorted(out.glob(f"{stem}-*.png"))


def probe(typ: Path, root: Path, out: Path) -> None:
    text = typ.read_text(encoding="utf-8")
    pattern = next((p for p in SIZES if p.search(text)), None)
    if pattern is None:
        print("probe: no font-size setting found to vary")
        return
    results = []
    for size in (5, 5.5, 6):
        # The copy sits next to the original so relative imports still resolve.
        tmp = typ.with_name(f".probe-{size:g}pt-{typ.name}")
        tmp.write_text(pattern.sub(lambda m: f"{m.group(1)}{size:g}{m.group(3)}", text, count=1), encoding="utf-8")
        pdf = out / f"probe-{size:g}pt.pdf"
        try:
            err = compile_sheet(tmp, pdf, root)
            results.append(f"{size:g}pt → {'compile error' if err else str(page_count(pdf)) + ' pages'}")
        finally:
            tmp.unlink(missing_ok=True)
    print("font probe: " + " · ".join(results))


def main() -> int:
    ap = argparse.ArgumentParser(description="Compile a cheat sheet and report whether it fits.")
    ap.add_argument("target", type=Path, help="course folder or a .typ file")
    ap.add_argument("--pages", type=int, default=2, help="page limit (default 2 = one A4 sheet, both sides)")
    ap.add_argument("--out", type=Path, help="where previews go (default: <tmp>/cheatsheet-check/<course>)")
    ap.add_argument("--dpi", type=int, default=110, help="preview resolution (default 110)")
    ap.add_argument("--cols", type=int, help="columns per page (default: read from the sheet, else 5)")
    ap.add_argument("--probe", action="store_true", help="also report page counts at 5, 5.5 and 6 pt")
    args = ap.parse_args()

    for tool in ("typst", "pdfinfo", "pdftoppm", "pdftotext"):
        if shutil.which(tool) is None:
            print(f"missing tool: {tool}", file=sys.stderr)
            return 1

    typ = (args.target / "cheatsheet.typ" if args.target.is_dir() else args.target).resolve()
    if not typ.exists():
        print(f"no such sheet: {typ}", file=sys.stderr)
        return 1
    root = find_root(typ)
    pdf = typ.with_suffix(".pdf")
    out = (args.out or Path(tempfile.gettempdir()) / "cheatsheet-check" / typ.parent.name).resolve()

    err = compile_sheet(typ, pdf, root)
    if err:
        print(f"compile failed:\n{err}")
        return 1

    pages = page_count(pdf)
    text = typ.read_text(encoding="utf-8")
    cols = args.cols or next((int(m.group(1)) for p in COLUMNS if (m := p.search(text))), 5)
    shown = pdf.relative_to(root) if pdf.is_relative_to(root) else pdf
    if pages <= args.pages:
        print(f"{shown}: {pages} page(s), limit {args.pages}: fits")
    else:
        print(f"{shown}: {pages} page(s), limit {args.pages}: OVER by {pages - args.pages}")

    area = text_area(pdf)
    if area:
        fill = column_fill(pdf, pages, cols, area)
        share = sum(fill) / len(fill)
        print(f"page {pages} columns: " + " ".join(f"{f:.0%}" for f in fill) + f"  → about {share:.0%} of that page used")
        sticking_out = overflows(pdf, pages, cols, area)
        if sticking_out:
            print(f"possible overflow ({len(sticking_out)} line(s)); check these in the previews:")
            for line in sticking_out[:12]:
                print("  " + line)
            if len(sticking_out) > 12:
                print(f"  … and {len(sticking_out) - 12} more")
        else:
            print("no text sticks out past a column edge")
    overlapping = collisions(pdf, pages)
    if overlapping:
        print(f"overlapping text ({len(overlapping)} spot(s)), usually a formula too long for its table cell:")
        for line in overlapping[:12]:
            print("  " + line)
        if len(overlapping) > 12:
            print(f"  … and {len(overlapping) - 12} more")
    else:
        print("no overlapping text")

    previews = render_previews(pdf, out, args.dpi)
    print("previews: " + ", ".join(str(p) for p in previews))

    if args.probe:
        probe(typ, root, out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
