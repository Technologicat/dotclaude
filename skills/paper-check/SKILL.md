---
name: paper-check
description: Check a claim against the paper it comes from, using Raven's arXiv tools (`raven-arxiv-search`, `raven-arxiv-download`) and `pdftotext`. Use before writing a citation or a paper's finding into anything durable — a brief, a sketch, a docstring, a commit message, PR text — when it was recalled from memory rather than read for this claim; when the user asks whether a paper says something; or when a search of arXiv by author, title, abstract or category would answer a question about the literature.
---

# Checking a claim against a paper

Most of the AI/ML literature this fleet works near is on arXiv as preprints, so a paper cited from memory can
usually be checked in a minute. That is the check *Separate what you verified from what you inferred* in the
global `CLAUDE.md` asks for, applied to the literature: a remembered finding arrives with exactly the confidence
of a read one.

## The tools

Both live in Raven's venv:

```bash
R=~/Documents/koodit/raven/.venv/bin
$R/raven-arxiv-search -q 'au:Keskar AND ti:"sharp minima"' -o -            # BibTeX to stdout, abstracts included
$R/raven-arxiv-download -o DIR 1609.04836                                    # or -b found.bib, every eprint in it
pdftotext DIR/*.pdf paper.txt                                                # then grep it
```

- **To read the metadata, print it**: `-o -` sends the BibTeX to stdout, for both `raven-arxiv-search` and
  `raven-arxiv2bib`. Write a file (`-o found.bib`) only when something reads it afterwards, such as
  `raven-arxiv-download -b`; without `-o`, the search writes `results.bib` in the working directory.

- **The query is a boolean expression**: words and `"quoted phrases"`, `AND`, `OR`, `ANDNOT`, parentheses. A bare
  term searches the title and the abstract.
- **A term can name one of arXiv's fields**: `ti:` title, `au:` author, `abs:` abstract, `co:` comment, `jr:`
  journal reference, `cat:` subject category, `rn:` report number, `all:` all of them. An author plus a phrase of the
  title finds a remembered paper directly.
- **Identifiers are not searched**; `raven-arxiv-download` (and `raven-arxiv2bib` for the metadata) take them as
  they are.
- **The papers go in the scratchpad**: they are sources for one claim, not project files.

## Read the body, not just the abstract

An abstract states the headline; the qualifier that changes it is usually in the body. So for the claim about to
be written, find the sentence that makes it (`grep` the extracted text) and quote it, with the section.

(Live case 2026-12-15: "larger batches steady GAN training", recalled from BigGAN. The abstract says nothing about
batch size; section 3 reports an eightfold batch improving the Inception Score by 46% and the same models then
collapsing — better results, not steadier training. The recalled claim had been written into a design sketch, and
was taken out before the check found what the paper actually says.)

## When it is not on arXiv

Books and journal-only papers need another route. For the bibliographic details of anything with a DOI, Crossref
answers without a browser: `curl -s https://api.crossref.org/works/<DOI>` returns the title, authors, venue,
volume, issue and pages as JSON. Only open-access papers and preprints can be read; there is no subscription.

For the text, fetch the page or PDF and extract it as above; some
publishers render text in ways that extract badly (a book's online edition split words apart, so a search for a
section heading found nothing), and then say that the source could not be searched rather than paraphrasing it
from memory.
