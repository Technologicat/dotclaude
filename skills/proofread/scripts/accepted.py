"""Export a reviewed document's text with every tracked change accepted, to check the pass by diffing.

    /usr/bin/python3 -I accepted.py SCRATCH_DIR REVIEWED OUT.txt

Opens REVIEWED without saving it, prints the number of tracked changes and margin notes, and writes OUT.txt.
Diff OUT.txt against a plain-text export of the original (see `worddiff.py`) to see that the fixes, and nothing
else, changed the text.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)  # -I leaves the script's directory off the path
sys.path.insert(0, os.path.join(HERE, "..", "..", "libreoffice", "scripts"))  # lo.py, from the libreoffice skill
import lo  # noqa: E402

scratch, src, out = sys.argv[1:4]
with lo.office(scratch) as (ctx, desktop):
    doc = lo.load(desktop, src)
    notes = 0
    e = doc.TextFields.createEnumeration()
    while e.hasMoreElements():
        if e.nextElement().supportsService("com.sun.star.text.textfield.Annotation"):
            notes += 1
    print("tracked changes:", doc.Redlines.getCount(), "| margin notes:", notes)
    disp = ctx.ServiceManager.createInstanceWithContext("com.sun.star.frame.DispatchHelper", ctx)
    disp.executeDispatch(doc.CurrentController.Frame, ".uno:AcceptAllTrackedChanges", "", 0, ())
    doc.storeToURL(lo.uno.systemPathToFileUrl(os.path.abspath(out)),
                   (lo.prop("FilterName", "Text (encoded)"), lo.prop("FilterOptions", "UTF8")))
    doc.close(True)
