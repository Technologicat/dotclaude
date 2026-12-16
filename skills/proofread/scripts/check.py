"""Dry-run the edit lists against a plain-text export of the manuscript, before touching the document.

    python3 check.py --edits EDITS_DIR MANUSCRIPT.txt

Reports every entry whose match count is not what it declares, and every pair of matches that overlap: a fix
inside another fix's text, or a note anchored on text a fix changes. Both must be resolved before `apply.py`,
since a tracked deletion leaves its text in the document and an anchor or a second fix would land on it. Exits 1
if anything is reported. The plain text and the document can differ slightly (tabs, fields), so `apply.py`
re-checks every count against the document itself.
"""
import argparse
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from edits import load_edits, norm  # noqa: E402

parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
parser.add_argument("--edits", required=True)
parser.add_argument("text")
args = parser.parse_args()

with open(args.text, encoding="utf-8-sig") as f:
    txt = f.read()
spans, problems = [], 0
for m in load_edits(args.edits):
    for kind in ("FIX", "NOTE"):
        for entry in getattr(m, kind):
            text, _, count, isre = norm(entry)
            pat = re.compile(text, re.M) if isre else re.compile(re.escape(text))
            found = [(x.start(), x.end()) for x in pat.finditer(txt)]
            if (count is None and not found) or (count is not None and len(found) != count):
                problems += 1
                print(f"COUNT {m.__name__} {kind}: want {count}, got {len(found)}: {text[:70]!r}")
            spans += [(s, e, m.__name__, kind, text) for s, e in found]
spans.sort()
for a, b in zip(spans, spans[1:]):
    if b[0] < a[1]:
        problems += 1
        print(f"OVERLAP {a[2]} {a[3]} {a[4][:50]!r} | {b[2]} {b[3]} {b[4][:50]!r}")
print(f"{len(spans)} matches, {problems} problems")
sys.exit(1 if problems else 0)
