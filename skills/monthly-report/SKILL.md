---
name: monthly-report
description: Build a monthly (or any date-range) cross-project activity report from Claude Code session logs — scope the window, extract per-project digests, verify releases against git tags, synthesize a technical summary, archive the digests, then write the executive summary that goes to the team and export it for email. Use when the user says "monthly activity report time", "pull the chatlogs and check what we've been building", or asks for a period summary of work across the fleet.
---

# Writing a monthly activity report

What the whole project fleet built during a period, drafted from Claude Code session
logs, as **two documents for two audiences**:

- **The technical summary** (`activity-report-YYYY-MM-vN.md`) is for the maintainer and
  the AI co-developer. It is the full record: every active project, the machine split,
  `substrate-independent`, the cross-cutting themes. Every project still gets a
  one-line gloss of what it *is*.
- **The executive summary** (`executive-summary-YYYY-MM.md`) is what goes to the
  maintainer's manager and team, who don't know the fleet. It is written from the
  technical one, after the maintainer has reviewed that. See *The executive summary*
  below for what it leaves out.

Extraction mechanics (invocation, options, model stamps) are in the `cc-log-extract`
skill; this skill owns the report pipeline around them.

## Where reports live

Machine-local and deliberately not recorded here — `~/.claude` is a public repo.
The output directory is in `SECRET-SAUCE.md` (imported into every session) under
*Monthly activity reports*, with auto-memory as a secondary hint. If neither has it,
ask.

## The pipeline

### 1. Scope the window

The report covers **session content**, not the calendar month, and the window is
bounded by its neighbours: it opens where the *previous* report's coverage line closed
and closes where the *next* one opens. Read both neighbours' coverage lines before
picking the bounds. For the usual case — the newest month, no next report — the upper
bound is the last session before today; for a back-fill or a re-draft of an older
month, it is the following report's start, and the windows must abut without gap or
overlap.

Four things make the window ragged, and each needs a deliberate call:

- **Boundary spanners.** A file's mtime is its *last* turn, so an mtime filter selects
  sessions by where they **ended**. Two consequences, both one-directional:
  - A session begun in April and resumed in May carries a May mtime and April content.
    The converse cannot occur — mtime never precedes the last turn — so the risk is
    pulling in earlier content, never missing later content.
  - mtime is local time; the `timestamp` fields inside the log are UTC. At UTC+3 a
    session ending 23:30 on the 31st has an mtime on the 1st of the next month, so it
    drops out of the window on a strict filter.

  Widen the mtime bounds by a day at each end, then open the first and last
  `timestamp` in every boundary file and assign it deliberately.
- **Logs are machine-local, and nothing syncs them.** `~/.claude/projects/` holds only
  the sessions run on *this* box, so a period spanning two machines needs a digest set
  from each. Run step 2 on both, then copy the `YYYY-MM/` folder across by hand; the
  report gets written wherever both sets have landed.

  Merge at the **digest** layer, not the report layer. Extraction is inherently
  machine-local; synthesis is the step that needs everything at once, and the
  cross-cutting sections are exactly what two separately-written reports cannot see.
  Raw logs stay where they are — synthesis never reads them.
- **A session still running when you draft.** A long-lived session — the kind a big
  sprint produces, weeks of turns in one file — can be live at the moment of writing,
  so the window closes at its last recorded turn: a **mid-session, mid-day boundary**,
  not the tidy day boundary the other cases give you.

  That is correct, and it needs to be *written into the coverage line* — timestamp,
  session UUID, and which machine — because next month's window opens **inside the same
  file**. A reader who assumes one file belongs to one month will either double-count
  its early turns or drop them. Name any work that was mid-flight at the cut, too, so
  the next report knows it is picking up a thread rather than starting one.
- **Work that lands after its own digest was extracted.** Extraction and drafting are not
  simultaneous: a digest set produced in the morning, a report written that evening, and
  a day's work in between that no digest contains. The gap widens when the two happen on
  different machines, since the other one keeps working after it has handed its digests
  over.

  The window is set by what the report *covers*, not by what the digests happen to hold,
  so bring that work in from git and the changelog — commit subjects and a changelog
  entry carry a day's work well enough for a report, even where a digest would have given
  the reasoning behind it. Two things to write down when you do:
  - **Mark the provenance in place** ("drawn from git and the changelog"), so a reader
    knows the narrative detail is thinner there by cause rather than by accident.
  - **Warn the next report.** Those turns are still in the log and *will* appear in the
    next extraction, having already been reported here. This is the double-count hazard
    of the running-session case arriving by a different route, and the coverage line is
    where it gets stopped.

Bounds widened by a day at each end, per the spanner note above; the extra files get
resolved by reading their timestamps, not by trusting the filter:

```bash
find ~/.claude/projects -name '*.jsonl' \
  -newermt '2026-04-30' ! -newermt '2026-06-02' \
  -printf '%TY-%Tm-%Td %TH:%TM  %10s  %p\n' | sort
```

### 2. Extract one digest per project

The top-level dirs under `~/.claude/projects/` are the source of truth for what was
worked on — not the fleet list in `CLAUDE.md`. One-off projects show up there and
deserve a section (May 2026 had `geography-figures`, which is in no fleet list).

**A project dir names a working directory, not a project**, so the mapping to report
sections is neither one-to-one nor stable. Resolve it before extracting:

- **One project, several dirs.** A checkout at two paths gets two dirs; a renamed
  directory leaves the old one behind holding all the history under the old name
  (chandra's early work sits under `imagegen-metadata-tools`). Both feed one section —
  concatenate the sessions rather than reporting the project twice.
- **Dirs that are not projects.** Scratchpad and `/tmp` working directories appear
  alongside the real ones. Skip them.

Run `cc-log-extract` once per project, that project's sessions in chronological
order, `--timestamps`, default `--tools summary`. Subagent transcripts live at
`<session-uuid>/subagents/agent-*.jsonl`; include or skip them deliberately.

The command is a symlink into the **substrate-independent** repo, where the script
lives, so a fix to it lands there — pulling `~/.claude` does not bring it. The
`cc-log-extract` skill has the options and the model-stamp semantics.

**Session logs are kept from 2026-11-06 on, and older months are partly gone.** Claude
Code prunes `~/.claude/projects/` at startup, by `cleanupPeriodDays` — about a month by
default. Until 2026-11-06 the default applied; since then the tracked `settings.json`
sets `36500`. Juha's reasons: both machines are single-user, the logs hold nothing
secret, and the ethnography and humour that end up in reports and talks happen
interleaved with daily work, in the sessions themselves. (An earlier decision, 2026-08-12,
had kept the default on the grounds that the logs are large and never re-read once the
digests exist; reversed.) For months before the change:

- **Past the old window, the archived digests in `YYYY-MM/` are the only record.**
  Sessions earlier than about 2026-10-07 survive only where the sweep had not run yet —
  the personal machine, started less often, still held logs from 2026-08-21 on the day of the change.
- **An empty scan of that period is not an idle period.** It can mean the logs are gone.
  Say which of the two it is, or say you cannot tell — a coverage line that implies an
  idle fortnight is a claim the evidence does not support.

### 3. Verify the releases against git

The *Releases shipped this period* section is the one part made of hard artifacts, so
don't take it from the session narrative — a release discussed in a session may not
have been cut, and one cut outside a session won't appear at all. Read the tags:

**Un-stale the checkouts first** — a local clone is a cached view, and it will happily
report last month's state. `~/.claude/scripts/fleet-pull.sh` does the whole fleet in
one go; its plain `git fetch --prune` brings new tags along with the branch. Two
conditions on using it:

- **No other Claude Code session running.** It stashes tracked changes and
  fast-forwards working trees, which is not something to do underneath another
  session's work.
- **Fleet projects only.** Its project table is the fleet list, so a one-off project
  that earned a report section (`geography-figures`) needs its own `git fetch`.

Then read the tags, whole list, and pick out the window's dates:

```bash
git -C ~/Documents/koodit/<project> tag --list \
  --sort=creatordate --format='%(creatordate:short)  %(refname:short)'
```

Don't `head` it — that answers "what shipped most recently" rather than "what shipped
during the window", and so returns the wrong tags for any month but the newest.

### 4. Synthesize

For a light month, read the digests directly. For a heavy one — raven's June digest
was 1.1 MB — fan out one subagent per digest, each returning a structured
"what was built" summary (deliverables, decisions, releases, per-session gist), then
write the report from those. That keeps the orchestrator's context clean enough to see
the cross-cutting work.

**Cross-cutting sections have to be assembled deliberately.** A per-project digest
cannot see that the same CI hardening pass touched all nine repos; only the
orchestrator, holding every summary at once, can.

**The digests are the evidence.** Where the report asserts *why* something was done,
that reason must be traceable to a digest or to the artifact itself. An unsourced
"which enabled…" or "this was needed because…" is where fabrication enters a document
nobody downstream can check — cut it, or go read the commit.

### 5. Archive the digests

Write them to `<report-dir>/YYYY-MM/<project>.md`, beside the report. The report
asserts what was built; the digests are the backing detail, and next month's report
often needs to look back at them.

**Suffix everything written into `YYYY-MM/` with the machine it came from** —
`raven-$(hostname).md`, unconditionally, even for a period that only ever ran on one
machine. The machine doing the extraction cannot know whether the other one also touched
that project, so a conditional rule is undecidable precisely when it matters: the two
folders have to merge without collisions, and a plain `raven.md` from each machine
silently loses one. The attribution survives in the archive as a free side effect.

**The rule is about the folder, not about digests**, so it covers any note left beside
them — a `README` recording which machine's set this is and where synthesis happens is
exactly the kind of file that collides, and it is worth writing precisely when there
*are* two sets to keep straight. `README-$(hostname).md`. The reflex to think "the
suffix is for the digests" is the failure: a generic name is a generic name whatever is
inside it.

**That gives the layout its invariant: everything in `YYYY-MM/` is per-machine and
merges by suffix; the report-dir root holds the synthesized documents — the technical
summary and the executive summary, with their exports — and nothing else.**
So a *partial* report — one machine drafting from its own digests before the sets are
merged — belongs in the folder too, as
`activity-report-YYYY-MM-$(hostname).md`. No `vN`: it is input to the report, not a
revision of it, and the version numbers belong to the one document at the root. Its
opening lines should say which digest set it was built from and what is therefore
missing.

Drafting a partial is worth doing rather than waiting — it is the step that surfaces
what the other machine still owes — but it must not be mistaken for the report, and the
filename is what prevents that.

### 6. Export for email (on request)

Outlook doesn't parse Markdown, so the report gets pasted in as rich text:

```bash
pandoc activity-report-2026-06-v0.md -o activity-report-2026-06-v0.docx   # or .odt
```

Plain invocation, no flags — the export exists to survive a copy-paste, not to carry
house styling. (`--reference-doc=template.docx` is the hook if that ever changes.)

## House format

```markdown
# Activity Report — June 2026

*Covers 2026-06-03 through 2026-06-29. Executive summary across active projects.
Drafted from Claude Code session logs; all work this period ran on Opus 4.8.*

---

## Releases shipped this period
                                  every release in the window, shipping projects only

## <project> — <one-line gloss of what the project is>
                                  opens with this project's release, or "No release
                                  this period"; only projects that saw work appear
### <component>                  (only where a project needs the breakdown)

## Cross-cutting: <named theme>   (e.g. fleet-wide CI supply-chain hardening)

## Cross-cutting themes
```

- **One section per active project** — the primary structure. Ordered by how much
  happened, each titled with a gloss of what the project *is*, and the dominant project
  of the period named as such in its opening line.

  **A project that saw no work gets no mention.** The audience is colleagues reading
  for what the month produced; a roll-call of untouched projects is noise to them.
  Absence in the report means absence of work, and that is the only thing it means.
- **Each project section opens with its releases** — hard artifact first, then the
  narrative of the work. For an active project that shipped nothing, say so ("No
  release this period"), so a reader looking at a substantial section can tell a
  quiet month from an omission.
- **Coverage line** (italic, under the title): the real date range from session
  contents, and the model(s) the work ran on. `cc-log-extract`'s model stamps give
  you the latter.
- **Releases shipped this period**, up top, is the executive skim: every release in
  the window, one line each, so a reader who wants only the artifacts never scrolls.
  It lists **only projects that actually shipped** — the per-project sections carry
  the "no release this period" notes, and repeating them here would rebuild the
  roll-call the previous rule cuts. The overlap with the project sections is
  deliberate: the two answer different questions.
- **Cross-cutting themes** at the end: three to five numbered items, each naming
  something the per-project sections can't say on their own.

## Style

Concise with good coverage — the report's length follows how much got done, so don't
target a line count. Cut back-story, never information. This is the `changelog` skill's
density rule, and the rest of that skill's guidance transfers directly:

- **Short items.** A bullet says what was built and what it does; the diagnostic trail
  stays in the commit message.
- **Nest subordinate detail.** A caveat or consequence belonging to an item goes in a
  child bullet, not flattened into a sibling (which reads as an independent
  deliverable) or crammed into the lead sentence (which buries it).

The failure this prevents: a report padded to look substantial, which the reader then
skims — and a report compressed to a fixed length, which drops real deliverables in a
heavy month. Density is the constraint; length is an output.

Assume no fleet knowledge. Spell out what a project is, what a component does, and why
a release mattered. Identifiers in backticks are fine — the audience is technical, just
not familiar with these particular repos.

**Matter-of-fact, no marketing angle, in both documents.** Report what was done, and
don't oversell it — the team is Finnish, and that is the register the maintainer wants
for them. Concretely:

- **No dramatizing a fix.** "CI fixes — a lint failure, the workflow renamed, …" rather
  than "its own CI was red on every run since it was introduced". The second is true
  and is the framing of a story.
- **No upgrading a partial result.** Where a feature only half-solves its problem, say
  which half: a status row saying the server is down is useful, and does not mean the
  app recovers from the outage. Claims like "fully keyboard-operable" need a source
  that says *fully*.
- **No "for the first time", "significantly", "major".** The numbers, where there are
  any, carry the weight.

**Check the previous report before calling something new.** Work from one month often
*ships* in the next, and a digest describing a feature does not say when it was built.
A tool that first appeared in last month's report is, this month, at most "first
released" — and a September fix to it is a fix, not a launch. (Live case 2026-09: two
bibliography tools and a CLI option were nearly reported as new; both were August's.)

## The executive summary

Written after the technical summary has been reviewed, from its content — never
straight from the digests. Format follows what the maintainer has actually sent
before (`executive-summary-*.odt` in the report dir is the reference): nested bullets
only, no headings, no coverage line, short items with a sub-bullet where a caveat or an
example belongs. English is fine; earlier ones were in Finnish. First person singular
for the maintainer ("the projects I maintain"), since it goes out under their name.
Exported with plain `pandoc` to `.odt` beside the `.md`.

**What it leaves out:**

- **`substrate-independent`.** Always.
- **`chandra`, by default.** It is a hobby project, so a general tool change stays out —
  November 2026's 0.4.0 did. Report it when a change touches something work-related.
  (The maintainer's call, 2026-12.) It stays in the technical summary like any active
  project.
  - The contrast case: `unpythonic` and `mcpyrate` updates are reported. Raven uses
    `unpythonic`.
- **The local AI server, and `m97`, its dashboard.** It is a personal server, not lab
  infrastructure (the maintainer's call, 2026-12). Raven work that merely ran there — the
  AMD port, `raven-mcp` — is reported on its own merits. Both stay in the technical summary.
- **Which machine did what.** Irrelevant to this audience.
- **Engineering-practice detail** — checkers, test discipline, how a bug was diagnosed —
  unless the maintainer asks for it. Keep the result, drop the method.
- **Work for a collaboration not yet ready to report** (e.g. a research study whose
  tooling is still growing). Ask.

**Cross-cutting themes are decided per case — ask before writing.** After the
technical summary is reviewed, list its themes with a recommendation for each: include
as a theme, fold into a project's bullets (a deadline that framed the month usually
opens that project's block), reduce to one line under *All projects*, or leave out.
Let the maintainer decide; the defaults above do not settle these.

## Versioning

`activity-report-YYYY-MM-vN.md` at the report-dir root, starting at `v0` for the draft.
Later versions are the user's own edits; write `v0` and stop there unless asked to
revise. Exports sit beside the `.md` with the same stem.

The executive summary is `executive-summary-YYYY-MM.md` beside it, unversioned: review
comments are applied to it in place.

A per-machine partial drafted before the digest sets are merged is *not* a version of
this: it is `activity-report-YYYY-MM-$(hostname).md` inside `YYYY-MM/`, and it never
enters the `vN` sequence. Root means synthesized and authoritative; the folder means
per-machine and mergeable.
