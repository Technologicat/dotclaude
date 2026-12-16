"""Word-level diff of two plain-text exports: the original, and the reviewed copy with its changes accepted.

    python3 worddiff.py ORIGINAL.txt ACCEPTED.txt > worddiff.txt

One line per change, `…context[old→new]`. Changes that only collapse a double space, or remove a zero-width
space, are left out, being the pass's mechanical cleanup.
"""
import difflib
import re
import sys

TOK = re.compile(r"\s+|\w+|[^\w\s]")


def read(path):
    with open(path, encoding="utf-8-sig") as f:
        return f.read().replace("\u200b", "").splitlines()  # ZERO WIDTH SPACE


def word_changes(a, b):
    ta, tb = TOK.findall(a), TOK.findall(b)
    for tag, i1, i2, j1, j2 in difflib.SequenceMatcher(None, ta, tb, autojunk=False).get_opcodes():
        old, new = "".join(ta[i1:i2]), "".join(tb[j1:j2])
        if tag != "equal" and re.sub(r"  +", " ", old) != new:
            yield f"…{''.join(ta[max(0, i1 - 6):i1])}[{old}→{new}]".replace("\n", " ")


# Paragraphs first, words only within the paragraphs that changed: a token-level match over the whole
# manuscript is quadratic in its length and takes many minutes, where nearly all of it is equal.
la, lb = read(sys.argv[1]), read(sys.argv[2])
n = 0
for tag, i1, i2, j1, j2 in difflib.SequenceMatcher(None, la, lb, autojunk=False).get_opcodes():
    if tag == "equal":
        continue
    for line in word_changes("\n".join(la[i1:i2]), "\n".join(lb[j1:j2])):
        n += 1
        print(line)
print(f"{n} changes", file=sys.stderr)
