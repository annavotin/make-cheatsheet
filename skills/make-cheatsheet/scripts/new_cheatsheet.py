#!/usr/bin/env python3
"""Set up <course-folder>/cheatsheet.typ from the make-cheatsheet template.

    python3 scripts/new_cheatsheet.py <course-folder> [--name NAME] [--code CODE] [--size 8] [--force]

* No cheatsheet.typ yet, or an empty one: writes the template with the title, course code
  and font size filled in.
* A sheet with real content: refuses with exit code 2, unless --force. With --force the
  old file is copied to cheatsheet.typ.bak first.

The title defaults to the folder name ("databases-101" -> "Databases 101").
"""
from __future__ import annotations

import argparse
import re
import shutil
import sys
from pathlib import Path

TEMPLATE = Path(__file__).resolve().parent.parent / "assets" / "cheatsheet-template.typ"


def has_content(text: str) -> bool:
    return any(line.strip() and not line.strip().startswith("//") for line in text.splitlines())


def main() -> int:
    ap = argparse.ArgumentParser(description="Set up <course-folder>/cheatsheet.typ from the make-cheatsheet template.")
    ap.add_argument("course", type=Path, help="course folder; the sheet is written inside it")
    ap.add_argument("--name", help="course name for the title (default: from the folder name)")
    ap.add_argument("--code", default="", help="optional course code shown before the name")
    ap.add_argument("--size", type=float, default=8, help="font size in pt (default 8)")
    ap.add_argument("--force", action="store_true", help="replace a sheet that already has content (keeps a .bak)")
    args = ap.parse_args()

    course = args.course.resolve()
    course.mkdir(parents=True, exist_ok=True)
    sheet = course / "cheatsheet.typ"

    if sheet.exists() and has_content(sheet.read_text(encoding="utf-8")):
        if not args.force:
            print(
                f"{sheet} already has content, so it was left alone.\n"
                "Continue it in its own layout, or re-run with --force to replace it (a .bak copy is kept).",
                file=sys.stderr,
            )
            return 2
        shutil.copy2(sheet, sheet.with_name("cheatsheet.typ.bak"))
        print(f"old sheet saved as {sheet.with_name('cheatsheet.typ.bak')}")

    name = args.name or re.sub(r"[-_]+", " ", course.name).strip().title()
    title = f"{args.code} {name}".strip()
    size = f"{args.size:g}pt"

    text = TEMPLATE.read_text(encoding="utf-8")
    text = text.replace("{{TITLE}}", title).replace("{{SIZE}}", size)
    sheet.write_text(text, encoding="utf-8")

    print(f"wrote {sheet}  ({title}, {size})")
    print("next: replace the placeholder headings with the course's topic groups and topics, then compile.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
