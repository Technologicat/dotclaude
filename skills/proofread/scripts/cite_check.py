"""Rough check of in-text author–year citations against the reference list, in a plain-text export.

    python3 cite_check.py MANUSCRIPT.txt [--heading References] [--stop "Attachment 1."]

Splits the text at the reference list's heading (a line of its own), collects `Name (2020)`, `Name et al., 2020`
and `Name & Other, 2020` citations from the body above it (up to `--stop`, if given, to leave out an appendix of
studies), and prints those whose first author has no entry, or has entries only for other years.

It matches the first author's surname and the year, nothing more, so expect false alarms — countries, months,
"Agenda 2030", multi-word surnames (`Boix Mansilla` is read as `Mansilla`) — and read every hit before
reporting it. A citation it reports is worth a `grep` of the reference list by hand.
"""
import argparse
import re

parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
parser.add_argument("text")
parser.add_argument("--heading", default="References")
parser.add_argument("--stop", default=None, help="text where the body to check ends (an appendix heading)")
args = parser.parse_args()

with open(args.text, encoding="utf-8-sig") as f:
    txt = f.read()
body, sep, refs = txt.partition(f"\n{args.heading}\n")
if not sep:
    raise SystemExit(f"no line reading exactly {args.heading!r}")
if args.stop:
    body = body.split(args.stop)[0]

years = {}
for line in refs.splitlines():
    m = re.match(r"\s*([^\s,(]+)[ ,].*?\((\d{4}[a-z]?|n\.\s?[ad]\.)", line)
    if m:
        years.setdefault(m.group(1).rstrip(","), set()).add(m.group(2)[:4])

cites = set()
NAME = r"[A-ZÀ-Ý][\w’'\-À-ÿ]+"
for m in re.finditer(rf"({NAME})(?: et al\.?| (?:&|and) {NAME}(?: {NAME})?)?,? \(?(\d{{4}})[a-z]?", body):
    cites.add((m.group(1), m.group(2)))
for name, year in sorted(cites):
    have = years.get(name)
    if have is None:
        print(f"{name} {year}: no entry for this first author")
    elif year not in have:
        print(f"{name} {year}: entries only for {sorted(have)}")
