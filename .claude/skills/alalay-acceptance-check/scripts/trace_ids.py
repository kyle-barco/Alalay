#!/usr/bin/env python3
"""Trace Alalay PRD requirement IDs to the code and tests that cite them.

Alalay tags code with the requirement it implements (`// SU-04`,
`enum SetupStep { language, // SU-01`). This script finds those tags in
lib/, test/, integration_test/ and android/, and prints a Markdown table
for one phase (or all requirements), so the acceptance check starts from
evidence instead of memory.

A tag is only a pointer. Read the cited code or test before marking a
requirement as met.

Usage (from the project root):
  python trace_ids.py --phase 2        # that sprint's IDs + every-phase IDs
  python trace_ids.py --all
  python trace_ids.py --ids CH-09 PA-06
"""
from __future__ import annotations

import argparse
import re
import sys
from collections import defaultdict
from pathlib import Path

# ID -> (priority, short title)
REQS: dict[str, tuple[str, str]] = {
    "CC-01": ("Must", "Nothing is sound-only"),
    "CC-02": ("Must", "Respectful short replies"),
    "CC-03": ("Must", "Confirm before saving"),
    "CC-04": ("Must", "Never guess"),
    "CC-05": ("Must", "No medical advice"),
    "CC-06": ("Must", "Private by default"),
    "CC-07": ("Must", "Core works offline"),
    "SU-01": ("Must", "Language choice"),
    "SU-02": ("Must", "Reading check sets text size"),
    "SU-03": ("Must", "Listening check sets volume/speed/pitch"),
    "SU-04": ("Must", "Medicine names and times (no dose)"),
    "SU-05": ("Must", "Practice time and family number"),
    "SU-06": ("Must", "Consent"),
    "SU-07": ("Must", "Permissions with spoken reasons"),
    "SU-08": ("Should", "Voice and speech pack check"),
    "HO-01": ("Must", "Two main actions"),
    "HO-02": ("Must", "Today at a glance"),
    "BA-01": ("Should", "Spoken camera guidance"),
    "BA-02": ("Must", "Capture by button or voice"),
    "BA-03": ("Must", "On-device OCR, temp image deleted"),
    "BA-04": ("Must", "Large captions with highlighting"),
    "BA-05": ("Must", "Read-aloud controls"),
    "BA-06": ("Must", "Ask about the document"),
    "BA-07": ("Must", "Date detection to reminder"),
    "BA-08": ("Must", "Save the document"),
    "BA-09": ("Must", "Medicine labels word for word"),
    "BA-10": ("Should", "Gallery screenshots"),
    "BA-11": ("Could", "Scam check (needs assessment)"),
    "CH-01": ("Must", "Push-to-talk"),
    "CH-02": ("Must", "Show what was heard"),
    "CH-03": ("Must", "Save by category"),
    "CH-04": ("Must", "Recall with time"),
    "CH-05": ("Must", "Synonyms"),
    "CH-06": ("Should", "Follow-ups"),
    "CH-07": ("Must", "Set reminders by voice"),
    "CH-08": ("Must", "Edit and delete by voice"),
    "CH-09": ("Must", "Medicine log closes reminder"),
    "CH-10": ("Should", "Everyday questions"),
    "CH-11": ("Must", "Urgent words"),
    "CH-12": ("Must", "Offline core phrases"),
    "CH-13": ("Could", "Pakinggan caption mode (group decision)"),
    "MA-01": ("Must", "Browse by category"),
    "MA-02": ("Must", "Edit and delete"),
    "PA-01": ("Must", "Exact-time alert, app closed"),
    "PA-02": ("Must", "Multimodal alert"),
    "PA-03": ("Must", "Fallback alert"),
    "PA-04": ("Must", "Answers logged"),
    "PA-05": ("Must", "Repeat and missed"),
    "PA-06": ("Must", "Answers become records"),
    "PA-07": ("Should", "Date reminder timing"),
    "PA-08": ("Must", "Survives reboot / clock / tz change"),
    "PA-09": ("Must", "No dose in reminders"),
    "SA-01": ("Must", "Daily invitation"),
    "SA-02": ("Must", "Up to three due items"),
    "SA-03": ("Must", "Template questions only"),
    "SA-04": ("Must", "Category rules"),
    "SA-05": ("Must", "Leitner schedule"),
    "SA-06": ("Must", "Forgiving answer check"),
    "SA-07": ("Must", "Kind feedback"),
    "SA-08": ("Must", "Retest a miss"),
    "SA-09": ("Must", "Logging"),
    "SE-01": ("Must", "Adjust comfort settings"),
    "SE-02": ("Must", "Delete everything"),
    "RE-01": ("Must", "Hidden researcher screen"),
    "RE-02": ("Must", "CSV export"),
    "RE-03": ("Must", "Scripted command test"),
    **{f"NF-{i:02d}": ("NF", t) for i, t in enumerate([
        "", "Responsiveness offline <=2s", "Responsiveness online <=5s / 8s fallback",
        "OCR speed <=3s", "Reminder accuracy <=1 min", "Contrast >=7:1",
        "Buttons >=64dp", "No clipped text at largest size", "Offline coverage",
        "Data only on phone, encrypted, no audio", "Data minimization to AI",
        "No data lost; transactions", "Compatibility / minSdk",
        "Filipino default with po; English", "Strict MVC; 0 analyze issues; rule tests",
        "Cost < US$10; cap; budget alert"], start=0) if i > 0},
}


def _range(prefix: str, a: int, b: int) -> list[str]:
    return [f"{prefix}-{i:02d}" for i in range(a, b + 1)]


PHASES: dict[int, list[str]] = {
    1: _range("SU", 1, 8) + ["CC-06"],
    2: _range("BA", 1, 5) + _range("BA", 7, 10) + ["MA-01", "MA-02"],
    3: _range("CH", 1, 12) + ["BA-06"] + _range("CC", 3, 5),
    4: _range("PA", 1, 9) + _range("SA", 1, 9),
    5: ["CC-07", "CH-12"] + _range("NF", 1, 8) + _range("RE", 1, 3),
    6: [k for k, (p, _) in REQS.items() if p == "Must"],
}
EVERY_PHASE = ["CC-01", "CC-02", "CC-06", "NF-09", "NF-10", "NF-11", "NF-13", "NF-14"]

ID_RE = re.compile(r"\b(CC|SU|HO|BA|CH|MA|PA|SA|SE|RE|NF)-(\d{2})\b")
# "SU-01 to SU-08" / "SU-01..SU-08" / "SU-01–SU-08" ranges in comments.
RANGE_RE = re.compile(
    r"\b(CC|SU|HO|BA|CH|MA|PA|SA|SE|RE|NF)-(\d{2})\s*(?:to|\.\.|–|-|—)\s*(?:\1-)?(\d{2})\b"
)
SCAN_DIRS = ["lib", "test", "integration_test", "android/app/src"]
EXTS = {".dart", ".kt", ".xml", ".kts", ".java"}


def scan(root: Path) -> dict[str, dict[str, list[str]]]:
    hits: dict[str, dict[str, list[str]]] = defaultdict(lambda: defaultdict(list))
    for d in SCAN_DIRS:
        base = root / d
        if not base.exists():
            continue
        kind = "test" if d in ("test", "integration_test") else "code"
        for f in base.rglob("*"):
            if f.suffix not in EXTS or not f.is_file():
                continue
            rel = f.relative_to(root).as_posix()
            for n, line in enumerate(f.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
                ids = {f"{m.group(1)}-{m.group(2)}" for m in ID_RE.finditer(line)}
                for m in RANGE_RE.finditer(line):
                    a, b = int(m.group(2)), int(m.group(3))
                    if a < b <= a + 20:
                        ids.update(_range(m.group(1), a, b))
                for i in ids:
                    hits[i][kind].append(f"{rel}:{n}")
    return hits


def fmt(refs: list[str], limit: int = 3) -> str:
    if not refs:
        return "—"
    shown = ", ".join(refs[:limit])
    return shown + (f" (+{len(refs) - limit})" if len(refs) > limit else "")


def main() -> int:
    ap = argparse.ArgumentParser()
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--phase", type=int, choices=sorted(PHASES))
    g.add_argument("--all", action="store_true")
    g.add_argument("--ids", nargs="+")
    ap.add_argument("--root", default=".")
    args = ap.parse_args()

    root = Path(args.root)
    if not (root / "pubspec.yaml").exists():
        print("Run from the Alalay project root (pubspec.yaml not found).", file=sys.stderr)
        return 2

    if args.all:
        ids = list(REQS)
    elif args.ids:
        ids = [i.upper() for i in args.ids]
    else:
        ids = PHASES[args.phase] + [i for i in EVERY_PHASE if i not in PHASES[args.phase]]

    hits = scan(root)
    title = f"Phase {args.phase}" if args.phase else "Selected requirements"
    print(f"## Requirement trace: {title}\n")
    print("| ID | Priority | Requirement | Cited in code | Cited in tests |")
    print("|---|---|---|---|---|")
    no_code, no_test = [], []
    for i in ids:
        prio, name = REQS.get(i, ("?", "unknown ID"))
        code, test = hits[i]["code"], hits[i]["test"]
        if not code:
            no_code.append(i)
        elif not test:
            no_test.append(i)
        tag = " (every phase)" if args.phase and i in EVERY_PHASE and i not in PHASES[args.phase] else ""
        print(f"| {i} | {prio} | {name}{tag} | {fmt(code)} | {fmt(test)} |")
    print()
    if no_code:
        print(f"**No code cites:** {', '.join(no_code)} (missing, or implemented without a tag; check).")
    if no_test:
        print(f"**Code but no test cites:** {', '.join(no_test)} (needs a test or a phone check).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
