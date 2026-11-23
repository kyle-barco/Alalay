#!/usr/bin/env python3
"""Lint Alalay's spoken reply templates against the design rules.

Checks every complete reply in a Dart templates file (default:
lib/utils/reply_templates.dart):

  CC-02  uses "po" and has at most three sentences
  CC-05 / PA-09 / SU-04  never states a dose (number + mg/ml/tablet/...)

A "complete reply" is a `static const String x = '...';` or a
`static String x(...) => '...';` whose text ends in . ? or !. Helpers that
return fragments ("8:15 ng umaga", "Nobyembre 20") have no final
punctuation and are skipped, so they are not false alarms.

Usage:
  python check_replies.py [path/to/reply_templates.dart] [--no-po]

--no-po skips the "po" rule (for an English templates file). Exit code 1
if any reply fails, so it can run in a pre-commit hook or CI.
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

DECL = re.compile(
    r"static\s+(?:const\s+)?String\??\s+(\w+)\s*(?:\([^)]*\))?\s*(=>|=)",
)
STRING_LIT = re.compile(r"'((?:[^'\\]|\\.)*)'|\"((?:[^\"\\]|\\.)*)\"")
# A sentence ends at . ? ! followed by whitespace or the end, but not at a
# decimal point (1,250.00) or a clock time (8:00).
SENTENCE_END = re.compile(r"(?<!\d)[.?!](?=\s|$)|(?<=\d)[.?!](?=\s|$)")
PO = re.compile(r"\bpo\b", re.IGNORECASE)
DOSE = re.compile(
    r"\d+(?:[.,]\d+)?\s*(?:mg|mcg|ml|mL|g\b|tableta|tablet|tabs?\b|capsules?|"
    r"kapsula|patak|drops?|units?|iu\b)",
    re.IGNORECASE,
)
INTERP = re.compile(r"\$\{[^}]*\}|\$\w+")


def extract(source: str):
    """Yield (name, line_no, text) for each String declaration."""
    for m in DECL.finditer(source):
        name = m.group(1)
        start = m.end()
        # The expression runs to the first ';' that is not inside a string.
        i, in_str, quote = start, False, ""
        while i < len(source):
            ch = source[i]
            if in_str:
                if ch == "\\":
                    i += 2
                    continue
                if ch == quote:
                    in_str = False
            elif ch in "'\"":
                in_str, quote = True, ch
            elif ch == ";":
                break
            i += 1
        expr = source[start:i]
        # Ternaries/switches produce several alternatives; check each literal
        # run separately only when the expression is a plain concatenation.
        literals = [a or b for a, b in STRING_LIT.findall(expr)]
        if not literals:
            continue
        plain = re.fullmatch(r"\s*(?:(?:'(?:[^'\\]|\\.)*'|\"(?:[^\"\\]|\\.)*\")\s*)+", expr)
        texts = ["".join(literals)] if plain else literals
        line_no = source.count("\n", 0, m.start()) + 1
        for t in texts:
            yield name, line_no, t


def check(path: Path, require_po: bool) -> list[str]:
    problems: list[str] = []
    checked = 0
    for name, line, text in extract(path.read_text(encoding="utf-8")):
        if name.startswith("_"):
            continue
        spoken = INTERP.sub("X", text).strip()
        if not re.search(r"[.?!]$", spoken):
            continue  # a fragment, not a complete reply
        checked += 1
        sentences = len(SENTENCE_END.findall(spoken))
        where = f"{path.as_posix()}:{line} {name}"
        if require_po and not PO.search(text):
            problems.append(f"{where}: no 'po' -> {text!r}")
        if sentences > 3:
            problems.append(f"{where}: {sentences} sentences (max 3) -> {text!r}")
        if DOSE.search(text):
            problems.append(f"{where}: looks like a dose -> {text!r}")
    print(f"Checked {checked} complete replies in {path.as_posix()}")
    return problems


def main(argv: list[str]) -> int:
    require_po = "--no-po" not in argv
    args = [a for a in argv if not a.startswith("--")]
    path = Path(args[0] if args else "lib/utils/reply_templates.dart")
    if not path.exists():
        print(f"Not found: {path}", file=sys.stderr)
        return 2
    problems = check(path, require_po)
    for p in problems:
        print("FAIL", p)
    if not problems:
        print("OK: every reply uses 'po', has at most 3 sentences, and states no dose.")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
