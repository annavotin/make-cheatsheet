---
name: make-cheatsheet
description: Set up and fill in an exam cheat sheet (`cheatsheet.typ`) for a course, in a dense landscape A4 Typst layout (default 8pt, 4 columns). Starts by asking the student where their lecture notes, slides, transcripts, past papers and examiner feedback are, which topics they're unsure about and which they know well, and what font size they can read. Then builds the sheet in priority passes (formulas first, then definitions and comparisons, then worked examples for weak topics), compiling and checking the fit after every pass. Use whenever the student asks to make, start, set up, fill in, add to, extend, finish, shrink or cut down a cheat sheet, cheatsheet, formula sheet or crib sheet ("make me a cheat sheet for my databases exam", "add more to my cheat sheet", "it's 3 pages, cut it down"), even if they don't name the skill.
---

# Make a cheat sheet

A cheat sheet holds what the student needs to *answer* exam questions: formulas, counting rules, comparisons and worked patterns, weighted towards what the exam actually asks and what the student is unsure about. It is not a summary of the course. Most exams that allow a sheet allow one A4 sheet, both sides, so space is the constraint and every line has to earn its place.

Build it in passes, most important first. Then the sheet is usable after every pass, and if space runs out, what's missing is the least valuable material.

`example/mlsys-cheatsheet.typ` in this skill's repository is a finished sheet at 8pt (a Machine Learning Systems course). It has working examples of every pattern below: tables, worked examples, a fletcher diagram.

## 0. Intake: ask before building

If a `cheatsheet-brief.md` already exists next to the sheet, read it, confirm in one line that it still holds, and skip to step 1. Otherwise ask the questions below in chat (not as multiple choice: most answers are free text), all in **one message**, then wait for the answers.

1. **Where are the course materials?** Ask for the folder path(s). Ask the student to download as much as they can before you start, because the sheet can only be as good as its sources. In rough order of value:
   - **past papers**, including mock exams and any solutions or mark schemes that exist
   - **examiner feedback / examiner reports** on past papers (they say what students got wrong and what markers wanted)
   - **tutorial or problem sheets**, with solutions if available
   - **lecture slides**, especially any recap or "what's examinable" slides
   - **lecture notes** (official notes or their own)
   - **lecture transcripts** or recordings' captions

   If they don't have a folder yet, suggest this layout and tell them to drop files in:

   ```
   <course>/
   ├── materials/
   │   ├── past-papers/      2023.pdf, 2024-mock.pdf, …
   │   ├── feedback/         examiner reports, marked scripts
   │   ├── tutorials/        problem sheets and solutions
   │   ├── slides/
   │   ├── notes/
   │   └── transcripts/
   └── cheatsheet.typ        (created by this skill)
   ```

2. **What does the exam allow?** How many sheets and sides, and is it handwritten-only or printed? If they don't know, assume one A4 sheet, both sides (2 pages), and say it's unconfirmed when you finish. If the exam is closed book, say so and build only if they still want the sheet as a revision exercise.
3. **Which topics are you unsure about?** These get formulas, comparisons and worked examples.
4. **Which topics do you know well?** These get a line or two, or nothing beyond the formulas a calculation needs.
5. **What font size can you comfortably read?** Default is **8pt**. Smaller fits more (two sides at 6pt hold roughly 1.8× what they hold at 8pt) but is harder to read under exam pressure.

Then write `cheatsheet-brief.md` next to where the sheet will go:

```markdown
# Cheat sheet brief — <course name>

- Materials: <paths, and what each holds>
- Allowance: <e.g. 1 × A4, both sides, printed> (confirmed / assumed)
- Font size: 8pt
- Unsure about: <topics>
- Know well: <topics>
- Left out on purpose: <filled in as you build>
```

Re-read it at the start of every later session and update it when the student changes their mind (a new weak topic, a bigger font, an extra side).

Don't open files the student hasn't pointed you at, such as their Downloads or unrelated folders.

## 1. The file and its skeleton

- Set up the file:

  ```bash
  python3 <skill-dir>/scripts/new_cheatsheet.py <course-folder> --name "<Course name>" [--code <course code>] [--size 8]
  ```

  It writes `<course-folder>/cheatsheet.typ` from `assets/cheatsheet-template.typ` with the title and font size filled in. If the sheet already has content, it refuses. Then read the existing sheet and continue it in its own layout. Convert a sheet to this layout only if the student asks, carrying every line across (`--force` keeps a `.bak`).
- Replace the placeholder headings:
  - `=` sections are the course's topic groups (lecture blocks, chapters, or the course's own syllabus sections), numbered ("1: Introduction"). `==` subsections are topics, with short titles.
  - End every subsection with `// end:<slug>`. Each pass adds content by replacing that marker with the new content plus the marker. That's one Edit per subsection, and you can send many Edits in one message.
  - Leave out topics the exam can't ask: slides marked as references or further reading, and anything a recap slide or the lecturer says is not assessable. Note them under "Left out on purpose" in the brief and say so when you finish.
  - Add subsections the exam needs that aren't course topics, e.g. "Counting rules & units" for a calculation-heavy course, or a comparison that spans several topics.
- Compile once to check the skeleton builds.

## 2. Read the evidence

Read in this order. The first sources tell you what the exam asks; the later ones supply the content.

| Source | What it tells you |
|---|---|
| Past papers, including mocks | The real exam shape: which topics, calculation or explain/compare, marks per part. List every question as (topic, shape, marks). |
| Examiner feedback / reports | What markers wanted and what students commonly got wrong. A recurring complaint ("candidates forgot to state units") tells you what a formula line must include. |
| Tutorials / problem sheets (solutions often include the questions) | Same lecturer, so the same question shapes, plus worked numbers to reuse. |
| Recap slides and anything the lecturer flagged ("this will be on the exam") | What's examinable and what's emphasised. |
| Lecture notes and transcripts | The content: formulas, definitions, the lecturer's own wording. Transcripts often contain exam hints said aloud. |
| Lecture slides | Topics the notes don't cover. Extract page by page into a scratch folder (`pdftotext -layout -f <p> -l <p>`, with a page marker per page). Look at a page as an image only when a diagram or formula doesn't survive text extraction. |

- Re-derive every number you copy from a solution. Answer keys have slips (swapped symbols, wrong rounding). Note any you find.
- When notes and slides disagree, follow the slides on the sheet and mention the disagreement when you finish.

Then weigh each topic by **exam relevance** (past papers, examiner feedback, tutorials, lecturer hints) against the **student's own confidence** (from the intake answers; topics they named neither way count as middling):

| | unsure | not mentioned | knows well |
|---|---|---|---|
| **examined** | formulas, comparison, worked example | formulas, comparison | formulas and a one-line method |
| **not examined** | formulas only | formulas only | one line, or nothing |

A formula that a calculation needs stays even when the student knows the topic. One line costs little; a blank in the exam costs marks.

## 3. Fill it in, in passes

If the sheet already has content, from an earlier session or written by the student, read it first. Work out which passes it has had and continue from the next one. A request like "add the KV cache to my sheet" is a one-item pass: put it in the right subsection, then check and show the result.

Students often edit the sheet themselves (in an editor such as VS Code with the Tinymist extension). Re-read the file before each pass and keep their changes, including any change to `#let size`.

Before each pass, say in a line what it covers. After each pass, run the check (step 4) and fix what it shows. Then show the student the PDF so they can redirect you early (send or attach the file if your environment supports it, otherwise give the path). Say what the pass added and how full the sheet is.

| Pass | Adds | Examples |
|---|---|---|
| 1. Formulas and recipes | Every equation, counting rule, unit conversion and lookup table needed to compute an answer, each with its symbols defined | FLOPs = #outputs × (2·len − 1); roofline P = min(peak, BW·OI); q = clip(round(r/S) + Z); ring all-reduce time |
| 2. Definitions and comparisons | What the 1–3 mark "explain / compare / why" parts ask: definitions, pros/cons tables, taxonomies, points the lecturer stressed | imperative vs declarative; output- vs weight-stationary; parallelism strategy → collective table |
| 3. Worked examples | Worked numbers for topics the student is unsure about and question types they haven't practised, labelled by source (`(T3)`, `(2023 Q2)`, `(mock)`) | a tutorial occupancy calculation; a mock question's backward-pass FLOPs |
| 4+. Extras, while space remains | Diagrams for "draw" questions, step tables, rules of thumb, remaining examinable content | a backward DAG drawn with fletcher; a ring all-reduce step table |

**Warnings sparingly.** Box a trap with `#warn[...]` only for a mistake examiner feedback says is common, or one the student tells you they keep making. Otherwise make the formula line itself exact, e.g. "(2 · len − 1)", which costs less space than a warning.

Stop adding when the next item wouldn't earn its space. Spare room is better spent on a bigger font (step 4) than on padding.

**How sheet content reads**

- No paragraphs: a bold run-in label (`#t[Label:]`), then a formula, a table or a short phrase.
- Use a table for any comparison of 2+ things on 2+ attributes.
- Define each symbol once, next to its formula. State units and assumptions (bias? FP32? padding?).
- Mark content that isn't from the course materials `(std)` (standard knowledge), and content from references or further-reading slides `(ref.)`, so the student knows what they can't cite.
- Past-paper answers you worked out yourself are your working, not a mark scheme. Say so when you finish.
- Read `references/typst-gotchas.md` before writing. The pitfalls that cause the most trouble:
  - `_` in plain text starts italics, so put identifiers in `$...$`.
  - Multi-letter words in math need quotes: `$"FLOPs"$`.
  - `#` needs escaping: `\#`.
  - A long formula in a table cell needs a ` · ` where it's allowed to break.

## 4. Check the fit

```bash
python3 <skill-dir>/scripts/check_cheatsheet.py <course-folder> --out <scratch-dir>/cheatsheet-check [--pages 2] [--probe]
```

The script:
- compiles the sheet in place
- reports the page count against the limit, and how full each column of the last page is
- lists lines that run past a column edge, and spots where words are drawn on top of each other (a formula too long for its table cell)
- writes PNG previews (110 dpi) to `--out`
- with `--probe`, also reports the page count at 5, 5.5 and 6 pt.

Typst gives no warning for either kind of overflow, and a formula that fits at one size can collide at another. Re-run the check after any font change, including one the student makes.

What to do with the result:
- **Fix every overflow and overlap the script lists.** Confirm each one in the previews first, since both checks are heuristics. Fixes are in `references/typst-gotchas.md`: add a ` · ` break point, split a block equation over lines with `\`, or widen the table column.
- **Look at every preview.** The script can't see a table squashed by a wide `auto` first column, a caption separated from its table or figure, or a heading stranded at the bottom of a column. For detail, crop at 300–400 dpi: `pdftoppm -r 300 -f <p> -l <p> -x <x> -y <y> -W <w> -H <h> -png <pdf> <out>`.
- **Over the limit:** first measure how far over. Compile a scratch copy at the target size and read the page count and last-page fill: needing 3.4 sides for 2 means cutting about 40%. Keep a `.bak` of the sheet before cutting if it isn't under version control. Then cut in this order:
  1. warning boxes, and worked numbers the student has clearly already practised
  2. history, trivia and `(std)` extras that no question needs
  3. never-examined topics, including course motivation
  4. fundamentals from topics the student said they know well
  5. wordy lines and table cells; small tables merged into one line.

  Keep every formula a calculation needs, the comparison tables, and points the lecturer flagged. Don't shrink the font below the student's chosen size without asking. When a cut is a judgement call, ask the student which to drop, and iterate until it genuinely fits.
- **Room to spare after the last useful pass:** bring back the most useful cut items first, such as a worked example for a topic they're unsure about. Then ask whether to keep the space for later additions or raise the font (`#let size`; `--probe` shows what fits).

## 5. Finish

Reply with:
- what each pass added
- how full the sheet is (sides used, share of the last side)
- what you left out and why, and which subsections you added or renamed
- what the student should verify: your own working on past-paper questions, answer-key slips, an unconfirmed allowance
- any disagreements you found between notes and slides.

Update `cheatsheet-brief.md` with anything that changed (left-out topics, font size). Don't commit to version control unless the student asks.
