"""Loading the edit lists: every `edits*.py` in a directory, in name order.

Each module defines two lists:

    FIX = [(old, new), (old, new, count), (pattern, new, count, "re"), ...]
    NOTE = [(anchor, text), (anchor, text, count), (pattern, text, count, "re"), ...]

A FIX becomes a tracked change, a NOTE a margin note at the end of its anchor. `count` is how many times the text
must occur in the document, default 1; `None` means "at least once". With "re", the first field is an ICU regular
expression, as LibreOffice's search takes it.
"""
import glob
import importlib.util
import os

__all__ = ["load_edits", "norm"]


def load_edits(directory):
    """Return the edit modules found in `directory`, in name order."""
    mods = []
    for path in sorted(glob.glob(os.path.join(directory, "edits*.py"))):
        spec = importlib.util.spec_from_file_location(os.path.splitext(os.path.basename(path))[0], path)
        m = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(m)
        mods.append(m)
    if not mods:
        raise SystemExit(f"no edits*.py in {directory}")
    return mods


def norm(entry):
    """`(text, replacement_or_note, count, is_regex)` from an entry of either list."""
    count = entry[2] if len(entry) > 2 else 1
    isre = len(entry) > 3 and entry[3] == "re"
    return entry[0], entry[1], count, isre
