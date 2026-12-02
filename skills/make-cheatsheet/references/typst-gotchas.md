# Typst pitfalls when writing a cheat sheet

Read this before writing sheet content. Most compile errors and ugly layouts come from the items below. `example/mlsys-cheatsheet.typ` in this skill's repository has working examples of every pattern here.

## Plain text (markup)

| Writing | Problem | Do this |
|---|---|---|
| `pid_m`, `d_k` in text | `_` toggles italics | math `$d_k$`, or backticks for code: `` `pid_m` `` |
| `a * b` in text | `*` toggles bold | `×` or `·` |
| `#outputs` | `#` starts code | `\#outputs` |
| a dollar amount | `$` starts math | `\$` |
| an email or `@name` | `@` starts a reference | `\@` |
| `<name>` with no spaces | becomes a label | add spaces or rephrase |
| a URL, `a // b` | `//` starts a comment | leave URLs out; write "a / b" |
| `~20` | `~` is a non-breaking space | `≈20` |
| a line starting `-`, `+`, `=`, `/ x:` | list, numbered list, heading, term list | reword so the line starts with something else |
| `[1, 2, 3]` | usually fine, but unbalanced brackets break | put vectors in math: `$[1, 2, 3]$` |

## Math

- Multi-letter names are looked up as variables, so `$FLOPs$` is an error. Quote words: `$"FLOPs" / "bytes"$`, `$N_"in"$`, `$P_"peak"$`.
- Built-in operators and functions: `max`, `min`, `log`, `exp`, `sin`, `ceil(x)`, `floor(x)`, `abs(x)`, `sqrt(x)`, `hat(x)`, `overline(x)`, `bold(W)`, `cal(O)`. Anything else gets quotes: `"gcd"(s, 32)`, `(a + b) "mod" 32`, `"argmax"_o`, `"softmax"(x)`, `"clip"(...)`.
- `a/b` makes a stacked fraction, which doubles the line height inline. Inline, write `a slash b`. Real fractions are fine in block equations (`$ ... $` with spaces inside the dollars).
- `..` isn't an ellipsis. Write `…`: `$[5, …, 8]$`. Avoid `{ }` in math; say "levels 0, ±2⁻³, …" in words.
- Typst only breaks inline math at operators. A long formula in a narrow table cell overflows into the next cell, so add ` · ` where a break is acceptable: `$H_o W_o N_f · (2 K_h K_w N_c − 1)$`. If it still collides, put it on two lines in the cell (`[$D_o H_o W_o N_f$ \ $· (2 K_d K_h K_w N_c − 1)$]`) or give that column more width.
- A block equation never wraps. Several formulas joined by `quad` on one line (`$ r = S(q − Z) quad q = … quad hat(r) = … $`) spill into the neighbouring columns once the font grows. Split it into lines with `\`, or into separate inline formulas.
- All of these depend on the font size: a sheet that is clean at 5pt can overflow at 5.5–6pt. Re-run `scripts/check_cheatsheet.py` after every size change; it lists both kinds of overflow.
- Unicode works in math and text: × · − ≤ ≥ ≈ → ⇒ ∈ ℝ ∂ ⌈ ⌉ ⊙ ⊤ Θ.
- Superscripts and subscripts take parentheses for groups: `2^(E − "bias")`, `C_(i j)`, `ℝ^(M × K)`.

## Layout

- **Table columns.** `columns: (auto, 1fr, …)` sizes the first column to its longest cell, so use it only when the first column is short ("FP32", "GEMV"). Otherwise give fractions, `(1fr, 1fr, 1fr)` or `(0.9fr, 1fr, 1fr)`; a long `auto` column squeezes the others into one-word lines.
- **Keep things together.** The template makes every table unbreakable. Wrap a caption with its table or figure in `#block(breakable: false)[...]` so they move to the next column together instead of splitting.
- **Raw text in a table cell** is fine: ``[`x[lane]`]``.
- **Diagrams and tables have to fit the column.** See "Column width at 8pt" below.
- **Header row.** The template bolds row 0 of every table. Start a table with a header row, or with an empty first cell `[]` when the row labels are the header.
- **Stranded headings.** The template's heading blocks are `sticky: true`, so a heading moves with the block after it. A heading followed by a short intro line and then an unbreakable table can still strand the intro; wrap the intro and the table in one `#block(breakable: false)[...]`.
- **Table text isn't justified** (`#show table.cell: set par(justify: false)`). Justified text in narrow cells spreads words far apart.
- **Column width at 8pt.** Four columns on landscape A4 are about 70 mm each, roughly 55 characters per line. A 3-column table leaves about 20 characters per cell, so keep cells to a phrase.

## Diagrams (fletcher 0.5.8)

The template imports fletcher (Typst downloads it on first compile):

```typst
#import "@preview/fletcher:0.5.8" as fletcher: diagram, node, edge

#block(breakable: false)[#t[Backward DAG] for …
#align(center, text(size: size * 0.75, diagram(
  spacing: (1.6mm, 2.4mm), node-stroke: 0.4pt, node-inset: 1.6pt,
  edge-stroke: 0.4pt, mark-scale: 55%,
  node((1.5, 0), [$overline(y) = g$ · 1×128], corner-radius: 1pt),
  node((1.5, 1), [$∂(−)$], shape: fletcher.shapes.circle),
  edge((1.5, 0), (1.5, 1), "-|>"),
  edge((1.5, 1), (0.5, 2), "-|>", label: $g$),
  // …
)))]
```

- Coordinates are (column, row) and can be fractional, which centres a parent above its two children.
- Size the diagram text relative to the body (`text(size: size * 0.75, diagram(...))`, about 6pt at 8pt) rather than in fixed points, so it scales if the font changes. Keep labels short (`overline(x)_1 = g V^⊤` rather than `∂L/∂x_1 = …`), or four nodes won't fit side by side in a 70 mm column.
- If the import fails (package not cached and no network), remove the import and the diagram, and use a step table instead.

## Checking the result

- After every compile, look at the previews from `scripts/check_cheatsheet.py`. Text extraction can't tell you a table is squashed or a formula overflows.
- To inspect detail, crop at 300–400 dpi: `pdftoppm -r 300 -f 1 -l 1 -x 0 -y 0 -W 1300 -H 1200 -png cheatsheet.pdf <out>`. At 300 dpi a landscape A4 page is about 3508 × 2480 px and each column is about 650 px wide.
