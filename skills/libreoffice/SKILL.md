---
name: libreoffice
description: Read and edit .odt and .docx documents from a script, through headless LibreOffice and its UNO API — search and replace, tracked changes attributed to a named author, margin notes (comments), accepting changes, exporting text or another format — and the traps LibreOffice sets for scripted edits. Use before writing or running anything that opens a document over UNO (`import uno`), before putting tracked changes or comments into a document, and before converting a document with `soffice --headless`.
---

# Scripting LibreOffice documents

LibreOffice can be driven headless from Python over UNO, which is how a document gets edits a person can review
in their own word processor: tracked changes they accept or reject, and comments in the margin. `scripts/lo.py`
starts it and connects; the rest is the UNO API, whose useful corners are below. The `proofread` skill is built
on this one and is the worked example: `../proofread/scripts/apply.py`.

## Running

- **Use the system Python**: `/usr/bin/python3 -I script.py`. It has the `uno` module, which comes with the
  distribution's LibreOffice; a project venv does not. `-I` keeps a venv's packages and the current directory
  out, and also leaves the script's own directory off `sys.path`, so a script importing a sibling module puts
  that directory on the path itself.
- **Give LibreOffice its own profile in a scratch directory** (`-env:UserInstallation=file://$SCRATCH/profile`).
  The user's profile is then untouched, and a LibreOffice the user has open keeps running. `lo.office` does this.
- **For a one-off conversion, no script is needed**:
  `soffice --headless -env:UserInstallation=file://$SCRATCH/profile --convert-to txt:Text --outdir $SCRATCH doc.odt`
  (`docx`, `pdf` likewise). Convert a copy, not the original.
- **Run anything long in the background with its output in a file**, and read the file. A few hundred edits on a
  long document take about five minutes.

## `lo.py`

```python
sys.path.insert(0, ".../skills/libreoffice/scripts")   # this skill's scripts directory
import lo

with lo.office(scratch, author="Claude") as (ctx, desktop):
    doc = lo.load(desktop, "copy.odt")          # hidden; .odt, .docx, ...
    ...
    doc.store()                                 # back to the same file, in its own format
    doc.close(True)
```

`author` is what tracked changes are attributed to: LibreOffice takes it from the profile's user name, which
`lo.office` sets. Margin notes carry their own author field (below). `lo.office` stops LibreOffice on the way
out, error or not.

## The API, in the parts that come up

- **Search**: `sd = doc.createSearchDescriptor()`, set `SearchString`, `SearchCaseSensitive`, and
  `SearchRegularExpression` for an ICU regular expression; `doc.findAll(sd)` gives the matches as ranges,
  table cells included. Count them before changing anything: a match that is not unique is a fix in
  the wrong place.
- **Tracked changes**: `doc.RecordChanges = True`, then edit through ranges and cursors (`range.setString(...)`,
  `text.createTextCursorByRange(...)` with `goRight(n, select)`). `doc.Redlines` lists them.
- **A margin note**: `ann = doc.createInstance("com.sun.star.text.textfield.Annotation")`, set `Author`,
  `Initials`, `Content` and `DateTimeValue` (a `com.sun.star.util.DateTime`), then
  `range.getText().insertTextContent(range.getEnd(), ann, False)`. Remove one with
  `anchor.getText().removeTextContent(ann)`; enumerate them through `doc.TextFields`.
- **Accept every change**: the dispatcher, `.uno:AcceptAllTrackedChanges`, on `doc.CurrentController.Frame`.
- **Save as another format**: `doc.storeToURL(url, (lo.prop("FilterName", "Text (encoded)"),
  lo.prop("FilterOptions", "UTF8")))`; `"MS Word 2007 XML"` for `.docx`, `"writer_pdf_Export"` for PDF.

## What LibreOffice does that a script has to work around

Each of these cost a run to find out (2026-12-15, the first proofreading pass).

- **A comment over a range can fail**, with `RuntimeException: no SwTextAttr inserted?`, and the failed call
  still inserts a comment. A try-then-fall-back doubles every comment. Insert point comments, at the end of the
  text they are about.
- **Replacing a whole range gives all of it the formatting of its first character**: an italic *n* in "(n = 12)"
  goes upright, a coloured run loses its colour. Replace only the part that changes — diff old against new by
  words, and set each changed run separately, from the end backwards so earlier offsets stay valid.
- **A tracked deletion keeps its text in the document**, and a search still finds it. A second edit, or a
  comment, aimed at text an earlier edit changed lands on the deleted text. Choose the targets so no two
  overlap, and do any sweeping cleanup (double spaces) last, skipping matches inside a tracked change.
- **Removing a comment while change recording is on keeps it**, as a tracked deletion. Turn `RecordChanges`
  off to remove one.
- **`soffice` holds on to inherited file handles.** If a script dies with LibreOffice still running and its
  output piped (`| tail`), the pipeline waits for the orphan until it is killed. `lo.office` gives it none of
  ours and stops it on the way out.
- **`@contextlib.contextmanager` loses UNO errors**: re-raising one, it sets `__traceback__`, which a UNO
  exception refuses, and the error reported is about that instead. `lo.office` is a class for this reason.
