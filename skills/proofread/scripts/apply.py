"""Apply a proofreading pass to a copy of a manuscript: fixes as tracked changes, notes as margin comments.

    /usr/bin/python3 -I apply.py --edits EDITS_DIR SCRATCH_DIR INPUT OUTPUT

INPUT is copied to OUTPUT, which is then edited in place and saved in the same format (`.odt` or `.docx`); INPUT
is never written. Prints a JSON report: entries whose count did not match (those are skipped), edits that crossed
a formatting boundary, and the totals. Takes a few minutes for a few hundred edits on a long manuscript.
"""
import argparse
import datetime
import difflib
import json
import os
import re
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)  # -I leaves the script's directory off the path
sys.path.insert(0, os.path.join(HERE, "..", "..", "libreoffice", "scripts"))  # lo.py, from the libreoffice skill
import lo  # noqa: E402
from edits import load_edits, norm  # noqa: E402
from com.sun.star.util import DateTime  # noqa: E402

parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
parser.add_argument("--edits", required=True, help="directory holding the edits*.py lists")
parser.add_argument("--author", default="Claude", help="name the changes and notes are attributed to")
parser.add_argument("--no-cleanup", action="store_true", help="leave double spaces and zero-width spaces alone")
parser.add_argument("scratch")
parser.add_argument("input")
parser.add_argument("output")
args = parser.parse_args()
if os.path.exists(args.output):
    raise SystemExit(f"{args.output} exists; not overwriting")

mods = load_edits(args.edits)
shutil.copyfile(args.input, args.output)
report = {"count_mismatch": [], "mixed_format": [], "notes": 0, "fixes": 0, "cleanup": {}}
TOK = re.compile(r"\s+|\w+|[^\w\s]")

with lo.office(args.scratch, author=args.author, initials=args.author[:1]) as (ctx, desktop):
    doc = lo.load(desktop, args.output)

    def find(text, isre):
        sd = doc.createSearchDescriptor()
        sd.SearchString = text
        sd.SearchCaseSensitive = True
        sd.SearchRegularExpression = isre
        found = doc.findAll(sd)
        return [found.getByIndex(i) for i in range(found.getCount())]

    def matched(kind, text, count, hits):
        if (count is None and hits) or (count is not None and len(hits) == count):
            return True
        report["count_mismatch"].append((kind, text[:80], count, len(hits)))
        return False

    def formats(rng):
        """The distinct character formats in a range: colour, weight, italics, super/subscript."""
        seen = set()
        pe = rng.createEnumeration()
        while pe.hasMoreElements():
            par = pe.nextElement()
            if not par.supportsService("com.sun.star.text.Paragraph"):
                continue
            te = par.createEnumeration()
            while te.hasMoreElements():
                por = te.nextElement()
                if por.getString():
                    seen.add((por.TextPortionType, por.CharColor, por.CharWeight,
                              por.CharPosture.value != "NONE", por.CharEscapement))
        return seen

    def apply_diff(hit, new, label):
        # Replace only the tokens that differ. Setting the whole match would give all of it the formatting of its
        # first character (an italic n in "(n = 12)" goes upright), and would show a reviewer a whole phrase
        # struck out for a one-word fix.
        old = hit.getString()
        ta, tb = TOK.findall(old), TOK.findall(new)
        offs = [0]
        for t in ta:
            offs.append(offs[-1] + len(t))
        ops = [op for op in difflib.SequenceMatcher(None, ta, tb, autojunk=False).get_opcodes() if op[0] != "equal"]
        text = hit.getText()
        for _, i1, i2, j1, j2 in reversed(ops):  # from the end, so earlier offsets stay valid
            c = text.createTextCursorByRange(hit.getStart())
            c.goRight(offs[i1], False)
            c.goRight(offs[i2] - offs[i1], True)
            if offs[i2] > offs[i1] and len(formats(c)) > 1:
                report["mixed_format"].append((label[:60], c.getString()[:60]))
            c.setString("".join(tb[j1:j2]))

    now = datetime.datetime.now()
    dt = DateTime()
    dt.Year, dt.Month, dt.Day, dt.Hours, dt.Minutes, dt.Seconds = (now.year, now.month, now.day,
                                                                    now.hour, now.minute, now.second)

    # Notes first, on the untouched text, and not recorded as changes. They go in as point notes at the end of the
    # anchor: a note over a range fails in some documents ("no SwTextAttr inserted"), and the failed call still
    # leaves a stray note behind, so a range attempt with a fallback doubles every note.
    doc.RecordChanges = False
    for m in mods:
        for entry in m.NOTE:
            anchor, note, count, isre = norm(entry)
            hits = find(anchor, isre)
            if not matched("NOTE", anchor, count, hits):
                continue
            for h in hits:
                ann = doc.createInstance("com.sun.star.text.textfield.Annotation")
                ann.Author = args.author
                ann.Initials = args.author[:1]
                ann.Content = note
                ann.DateTimeValue = dt
                h.getText().insertTextContent(h.getEnd(), ann, False)
                report["notes"] += 1

    doc.RecordChanges = True
    for m in mods:
        for entry in m.FIX:
            old, new, count, isre = norm(entry)
            hits = find(old, isre)
            if not matched("FIX", old, count, hits):
                continue
            for h in hits:
                apply_diff(h, new, old)
                report["fixes"] += 1

    if not args.no_cleanup:
        # Last, and never inside a tracked change: a deletion keeps its text in the document, so a search still
        # finds the double spaces the fixes above removed.
        def in_redline(h):
            for i in range(doc.Redlines.getCount()):
                r = doc.Redlines.getByIndex(i)
                try:
                    t = r.RedlineStart.getText()
                    # compareRegionStarts(A, B) is 1 when A starts before B; compareRegionEnds likewise.
                    if t.compareRegionStarts(h, r.RedlineEnd) == 1 and t.compareRegionEnds(h, r.RedlineStart) == -1:
                        return True
                except Exception:  # the two ranges are in different texts (a table cell, a footnote)
                    pass
            return False

        for label, text in (("zero-width space", "\u200b"),  # ZERO WIDTH SPACE
                            ("double space", "  ")):
            done = skipped = 0
            for h in find(text, False):
                if in_redline(h):
                    skipped += 1
                    continue
                c = h.getText().createTextCursorByRange(h.getStart())
                c.goRight(1, True)  # one character: one space of the two, or the zero-width space
                c.setString("")
                done += 1
            report["cleanup"][label] = {"done": done, "skipped_in_tracked_change": skipped}

    doc.store()
    doc.close(True)

print(json.dumps(report, indent=1, ensure_ascii=False))
