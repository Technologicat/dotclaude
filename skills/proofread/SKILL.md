---
name: proofread
description: Proofread a manuscript (.odt or .docx) for its authors — English fixes as tracked changes and margin notes for what needs their judgement (broken sentences, logical inconsistencies, numbers that disagree, leftovers from earlier papers, citations missing from the reference list), in a new copy made through headless LibreOffice. Use when asked to proofread, language-check or review a paper, article or thesis, or to put tracked changes or comments into an .odt or .docx.
---

# Proofreading a manuscript

The request this skill carries, as Juha first made it (2026-12-15, for a co-authored paper):

> In a new copy, with change tracking, could you:
> - Check the English?
>   - Simple spelling and grammar fixes are fine to apply directly, as tracked changes.
>   - If a sentence is too broken to make out what it is trying to say, flag it with a margin note: very briefly,
>     your interpretation, and a possible rewording. The authors review these afterwards.
> - Check for logical inconsistencies or hard-to-follow arguments? A suggestion note on each is welcome.
> - And anything else you'd like to comment on.

The authors found the result thorough and useful, and submitted after one day of working through it. What follows
is how it was done, and what to look for.

## The deliverable

- **A copy beside the original**, its name the original's with `-language-review` before the extension. Never
  write to the original; `apply.py` refuses to overwrite its output.
- **Fixes as tracked changes**, attributed to "Claude", touching only the words that change.
- **Notes as margin comments**, each one short: what is wrong, your reading where the text is unclear, and a
  suggested rewording in quotes. One note per issue, at the place it is about.
- **A report in the session**, grouped by kind with the most consequential first (numbers, then leftovers,
  repetition, undefined terms, references), naming what you changed that is a wording choice rather than a
  correction, so the authors know which changes to read first.

## What is a fix and what is a note

**Fix directly**: spelling, agreement, articles, prepositions, punctuation, a word plainly wrong in context, the
citation format the paper already uses (`et al.,` with its comma, author order within a parenthesis, a Finnish
`ym.` for `et al.`), heading capitalization, typos inside tables, broken DOIs where the right one is evident.

**Note, do not change**:
- **Meaning.** Anything a reader could take two ways, and every rewrite of a sentence that is broken rather than
  merely ungrammatical: the note gives your reading and a suggestion, and the authors choose.
- **Facts you have not checked against a source**: a year, a page number, a name. Where you *have* checked —
  the reference list, a paper read for the purpose — fix it and say so in a note.
- **Style choices** the authors may hold: British against American spelling throughout is one note, not two
  hundred changes.

## What to look for, beyond the English

The language fixes were most of the volume; these were most of the value. Every one turned up in the first run.

- **Numbers that disagree.** Totals against their parts (add them up), the same count in two sections, counts in
  the abstract against Methods and the flowchart, a table against the sentence citing it. For a paper with a
  data pipeline, ask whether the authors keep a list of known corrections (the first time, there was one, in the
  figures project's notes) and apply those as fixes.
- **Leftovers from earlier papers in a series.** A paragraph written for one paper and reused in the next keeps
  its subject's words: the earlier paper's subject named where the new one's belongs, sometimes twice in one
  section. Search the text for the other papers' subjects. And where a term is used but never defined, the earlier
  paper of the series often defines it; say where.
- **Repeated passages.** Copy-edited drafts accumulate paragraphs that appear twice, near-verbatim — between the
  introduction and the background, between Findings and Discussion, two adjacent paragraphs. Note each pair.
- **Terms used and never defined**, and abbreviations introduced after their first use.
- **Claims that outrun the evidence**: "the findings show X is unknown to educators" from studies that merely do
  not mention X; "this is because…" where the source gives a correlation.
- **Citations against the reference list, and the list against the `.bib`.** `cite_check.py` lists in-text
  citations whose first author has no entry, or no entry for that year; `raven-checkrefs` compares the list with
  the bibliography it was written from (procedure, step 3). Both are rough; read each hit, then report the real
  ones in one note at the reference list's heading.
- **Pasted fragments** in odd places: a sentence from the Methods inside a table cell.

## Procedure

Scripts are in `scripts/`. The LibreOffice ones need the system Python, which has `uno`: run them as
`/usr/bin/python3 -I script.py`. Work in a scratch directory.

1. **Export the text**: `soffice --headless -env:UserInstallation=file://$SCRATCH/profile --convert-to txt:Text
   --outdir $SCRATCH copy.odt` (on a copy; for a `.docx`, the same). The separate profile keeps a LibreOffice the
   user has open out of it.
2. **Read the whole body** in chunks of a few hundred lines, and write each chunk's edits to its own
   `edits1.py`, `edits2.py`, … as you go, before reading on. The format is in `scripts/edits.py`. A summary of
   what you meant to change does not survive a long read; the file does.
   - Copy each `old` string **from the text exactly**, double spaces and odd punctuation included.
   - Make it unique: add context until it occurs once, or give the count (`2` where both copies get the same
     fix). Use a regular expression (`"re"`) only where plain text cannot single out the match.
   - **Anchor every note on text no fix touches.** A tracked deletion keeps its text in the document, so text a
     fix changes is still found by a search, and a note anchored over it lands somewhere unexpected.
3. **Check citations**, in two halves:
   - **The text against the reference list**: `python3 scripts/cite_check.py ms.txt --stop "Attachment 1."` (the
     stop leaves out an appendix listing the reviewed studies).
   - **The reference list against the authors' `.bib`, when there is one**: `raven-checkrefs refs.bib
     manuscript.odt --no-audit` (Raven's venv). It reports records the list leaves out, list entries with no
     record, and near-miss titles with a runner-up score to judge the margin by. A review paper usually has a
     `.bib` of its reviewed studies; ask whether one exists for the whole reference list.
4. **Dry run**: `python3 scripts/check.py --edits EDITS_DIR ms.txt` until it reports no count mismatches and
   no overlaps.
5. **Apply**: `/usr/bin/python3 -I scripts/apply.py --edits EDITS_DIR $SCRATCH original.odt $SCRATCH/out.odt
   > report.json`, in the background: a few hundred edits take about five minutes. Read the report:
   `count_mismatch` entries were skipped; `mixed_format` lists the edits that crossed a formatting boundary, to
   look at in the document.
6. **Verify**: `scripts/accepted.py` exports the text with every change accepted, and `scripts/worddiff.py`
   diffs it against the original's text, in a second or two. Read the diff: it should contain your fixes and
   nothing else. Check that the number of margin notes is the number you wrote.
7. **Deliver**: copy `out.odt` beside the original with the `-language-review` name, and keep the edit lists
   with the paper's own project (not in this public repository: they quote the manuscript).

## What LibreOffice does that the scripts work around

Each of these cost a run to find out, and each is handled in `apply.py`. Worth knowing before changing it.

- **A margin note over a range fails** in some documents, with `RuntimeException: no SwTextAttr inserted?`, and
  the failed call still inserts a note. So the notes are point notes at the end of their anchor.
- **Replacing a whole match flattens its formatting** to that of its first character: an italic *n* in
  "(n = 12)" goes upright, a coloured run loses its colour. So a fix replaces only the tokens that differ.
- **A removed note stays in the file if change recording is on**, as a tracked deletion. Remove notes with
  `RecordChanges` off.
- **Tracked deletions are still in the text a search sees**, which is why the cleanup of double spaces runs
  last and skips anything inside a tracked change.
- **`soffice` holds a pipe open.** If the script's output is piped through `tail` and the script dies, the
  pipeline waits for the orphaned `soffice` until it is killed. `lo.office` starts it with no handle on stdout,
  and stops it on the way out, error or not; redirect output to a file anyway.

To change a review already delivered — corrections the authors confirm later, a note to withdraw — edit the
lists and rerun from the original rather than patching the review copy: the rerun is five minutes, and the
lists stay the complete record of the pass.
