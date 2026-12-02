# make-cheatsheet

A [Claude Code](https://claude.com/claude-code) skill that builds a dense, exam-ready cheat sheet in [Typst](https://typst.app) from your own course materials.

![Example sheet](example/mlsys-cheatsheet-p1.png)

## What it does

1. **Asks first.** Where your lecture slides, notes, transcripts, past papers and examiner feedback are (and asks you to download as much as you can), what the exam allows, which topics you're unsure about and which you know well, and what font size you can read (default 8pt). Your answers are saved to `cheatsheet-brief.md` so later sessions can pick up where you left off.
2. **Reads the evidence.** Past papers and examiner feedback decide what the exam actually asks; notes and slides supply the content.
3. **Builds in passes**, most valuable first, so the sheet is usable at every stage:
   1. formulas and recipes
   2. definitions and comparison tables
   3. worked examples for topics you're unsure about
   4. diagrams and extras while space remains
4. **Checks the fit** after every pass: page count, column fill, and formulas that overflow their column or table cell (Typst doesn't warn about these). If it's over, it cuts the least valuable material first and asks you about judgement calls.

The layout is landscape A4, 4 columns, dark section bars and bold maths, from a Typst template by Aidan P. See [`example/mlsys-cheatsheet.pdf`](example/mlsys-cheatsheet.pdf) for a finished sheet from a Machine Learning Systems course.

## Install

Requirements: [Typst](https://github.com/typst/typst) (`brew install typst`), Poppler (`brew install poppler`, for `pdftotext`/`pdftoppm`), Python 3.

Copy the skill into your personal skills folder (available in every project):

```bash
git clone https://github.com/annavotin/make-cheatsheet.git
cp -R make-cheatsheet/skills/make-cheatsheet ~/.claude/skills/
```

Or into one project only: `cp -R make-cheatsheet/skills/make-cheatsheet <project>/.claude/skills/`.

## Use

In Claude Code, ask something like:

> Make me a cheat sheet for my Operating Systems exam.

Claude will ask where your materials are and the other intake questions, then build `cheatsheet.typ` and `cheatsheet.pdf` in your course folder. Later: "add paging to my cheat sheet", "it's 3 pages, cut it down", "make the font bigger".

You can also edit `cheatsheet.typ` yourself (VS Code + the Tinymist extension gives a live preview); the skill keeps your edits.

## Files

```
skills/make-cheatsheet/
├── SKILL.md                     the instructions Claude follows
├── assets/cheatsheet-template.typ
├── references/typst-gotchas.md  Typst pitfalls for dense sheets
└── scripts/
    ├── new_cheatsheet.py        writes a fresh sheet from the template
    └── check_cheatsheet.py      compiles, checks fit and overflows, renders previews
example/                         a finished sheet (.typ, .pdf)
```

## Credits

The Typst cheat sheet template is by Aidan P.

## Licence

MIT
