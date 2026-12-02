// {{TITLE}} — cheat sheet
// Typst template by Aidan P. Set up by the make-cheatsheet skill. Landscape A4, 4 columns, dark section bars,
// grey subsection bars, bold maths, New Computer Modern.
// Inside each subsection, content runs in priority order: formulas, then definitions, then examples.
// Each subsection ends with a `// end:<slug>` marker; later passes add content just above it.
//
// Build:  typst compile cheatsheet.typ
// Density: {{SIZE}} is the student's chosen size. Cut content rather than go below it (ask first if it can't fit).

#import "@preview/fletcher:0.5.8" as fletcher: diagram, node, edge

#let size = {{SIZE}}
#let dark = rgb("#2e3e50")
#let pale = rgb("#eceff1")

#set page(paper: "a4", flipped: true, margin: (x: 5mm, y: 5mm), columns: 4)
#set columns(gutter: 3mm)
#set text(size: size, font: "New Computer Modern", hyphenate: true)
#set par(justify: true, leading: 0.2em, spacing: 0.2em)
#set list(indent: 0.3em, body-indent: 0.3em, spacing: 0.2em, tight: true)
#set enum(indent: 0.3em, body-indent: 0.3em, spacing: 0.2em, tight: true)
#set table(inset: 0.2em, stroke: 0.5pt + black)
#show table.cell.where(y: 0): set text(weight: "bold")
#show table.cell: set par(justify: false)
#show table: it => block(breakable: false, it)
#show math.equation: set text(weight: "bold")
#show math.equation.where(block: true): set block(above: 0.25em, below: 0.25em)
#show raw: set text(font: "DejaVu Sans Mono", size: size * 0.92)

// Section bar: dark, rounded, white bold text. `sticky` keeps a heading with what follows it.
#show heading.where(level: 1): it => block(
  width: 100%, fill: dark, radius: 1.5pt, breakable: false, sticky: true,
  inset: (x: 0.4em, y: 0.2em), above: 0.35em, below: 0.2em,
  text(size: size * 1.3, weight: "bold", fill: white, it.body),
)
// Subsection bar: pale grey, rounded, dark bold text.
#show heading.where(level: 2): it => block(
  width: 100%, fill: pale, radius: 1pt, breakable: false, sticky: true,
  inset: (x: 0.35em, y: 0.08em), above: 0.25em, below: 0.15em,
  text(size: size * 1.1, weight: "bold", fill: dark, it.body),
)

// Bold run-in label, e.g. #t[Arithmetic intensity:] FLOPs / bytes.
#let t(body) = text(weight: "bold", body)
// A common trap (examiner feedback, or one the student keeps making). Use sparingly (see SKILL.md, pass 3).
#let warn(body) = block(
  width: 100%, fill: rgb("#fdecea"), radius: 1pt, breakable: true,
  inset: (x: 0.3em, y: 0.15em), above: 0.2em, below: 0.2em,
  [#text(fill: rgb("#b3261e"), weight: "bold")[⚠ ]#body],
)

// Placeholder headings. `=` = a course topic group, `==` = a topic.
// Replace them with the course's own, and keep one `// end:<slug>` marker per subsection.
= 1: First topic group
== First topic
// end:first-topic
== Second topic
// end:second-topic

= 2: Second topic group
== Third topic
// end:third-topic
